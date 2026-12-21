#!/usr/bin/env python3
"""Verify a Windows PE Authenticode signature and RFC 3161 timestamp using OpenSSL.

Computes the PE Authenticode digest per Microsoft's PE/COFF specification,
extracts the embedded PKCS#7 SignedData and nested RFC 3161 TimeStampToken,
verifies both chains against pinned Microsoft root certificates at the verified
timestamp time using `openssl cms -verify`, checks the TSA messageImprint
against the signer's encryptedDigest, and asserts the code-signing leaf subject
is Microsoft Corporation.
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tempfile

OID_SHA1 = "1.3.14.3.2.26"
OID_SHA256 = "2.16.840.1.101.3.4.2.1"
OID_SHA384 = "2.16.840.1.101.3.4.2.2"
OID_SHA512 = "2.16.840.1.101.3.4.2.3"
OID_SPC_INDIRECT_DATA = "1.3.6.1.4.1.311.2.1.4"
OID_NESTED_SIGNATURE = "1.3.6.1.4.1.311.2.4.1"
OID_MS_RFC3161_TIMESTAMP = "1.3.6.1.4.1.311.3.3.1"
OID_RFC3161_TIMESTAMP = "1.2.840.113549.1.9.16.2.14"

HASH_BY_OID = {
    OID_SHA256: "sha256",
    OID_SHA384: "sha384",
    OID_SHA512: "sha512",
}

EXPECTED_SIGNER_SUBJECTS = {
    "C=US, ST=Washington, L=Redmond, O=Microsoft Corporation, CN=Microsoft Corporation",
    "CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, ST=Washington, C=US",
    "/C=US/ST=Washington/L=Redmond/O=Microsoft Corporation/CN=Microsoft Corporation",
}


class VerificationError(RuntimeError):
    pass


def _read_tlv(buf: bytes, pos: int) -> tuple[int, int, int, int]:
    """Read one DER TLV at pos. Returns (tag, content_start, content_end, next_pos)."""
    if pos >= len(buf):
        raise VerificationError("Truncated DER structure")
    tag = buf[pos]
    pos += 1
    if (tag & 0x1F) == 0x1F:
        while pos < len(buf) and (buf[pos] & 0x80):
            pos += 1
        pos += 1
    if pos >= len(buf):
        raise VerificationError("Truncated DER length")
    first = buf[pos]
    pos += 1
    if first < 0x80:
        length = first
    elif first == 0x80:
        raise VerificationError("Indefinite DER length is not allowed")
    else:
        nbytes = first & 0x7F
        if pos + nbytes > len(buf):
            raise VerificationError("Truncated DER long length")
        length = int.from_bytes(buf[pos : pos + nbytes], "big")
        pos += nbytes
    end = pos + length
    if end > len(buf):
        raise VerificationError("DER element extends past end of buffer")
    return tag, pos, end, end


def _iter_children(buf: bytes, start: int, end: int) -> list[tuple[int, int, int, bytes]]:
    items = []
    pos = start
    while pos < end:
        tag, cs, ce, nxt = _read_tlv(buf, pos)
        items.append((tag, cs, ce, buf[pos:nxt]))
        pos = nxt
    return items


def _decode_oid(raw: bytes) -> str:
    if not raw:
        raise VerificationError("Empty OID")
    first = raw[0]
    parts = [first // 40, first % 40]
    val = 0
    for b in raw[1:]:
        val = (val << 7) | (b & 0x7F)
        if not (b & 0x80):
            parts.append(val)
            val = 0
    return ".".join(str(p) for p in parts)


def _decode_generalized_time(raw: bytes) -> int:
    text = raw.decode("ascii")
    m = re.fullmatch(r"(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(?:\.\d+)?Z", text)
    if not m:
        raise VerificationError(f"Unsupported GeneralizedTime format: {text!r}")
    dt = datetime(
        int(m.group(1)),
        int(m.group(2)),
        int(m.group(3)),
        int(m.group(4)),
        int(m.group(5)),
        int(m.group(6)),
        tzinfo=timezone.utc,
    )
    return int(dt.timestamp())


def extract_pe_authenticode(pe_bytes: bytes) -> tuple[bytes, dict[str, bytes]]:
    """Parse PE/COFF headers, extract PKCS#7 SignedData DER, and compute Authenticode hashes."""
    if len(pe_bytes) < 0x40 or pe_bytes[:2] != b"MZ":
        raise VerificationError("Input is not a valid PE file (missing MZ header)")
    e_lfanew = struct.unpack_from("<I", pe_bytes, 0x3C)[0]
    if e_lfanew + 24 > len(pe_bytes) or pe_bytes[e_lfanew : e_lfanew + 4] != b"PE\x00\x00":
        raise VerificationError("Input is not a valid PE file (missing PE signature)")

    opt_offset = e_lfanew + 24
    opt_size = struct.unpack_from("<H", pe_bytes, e_lfanew + 20)[0]
    if opt_offset + opt_size > len(pe_bytes) or opt_size < 96:
        raise VerificationError("Truncated PE optional header")

    magic = struct.unpack_from("<H", pe_bytes, opt_offset)[0]
    if magic == 0x10B:  # PE32
        checksum_offset = opt_offset + 64
        num_rva_offset = opt_offset + 92
        dd_offset = opt_offset + 96
    elif magic == 0x20B:  # PE32+
        checksum_offset = opt_offset + 64
        num_rva_offset = opt_offset + 108
        dd_offset = opt_offset + 112
    else:
        raise VerificationError(f"Unsupported PE optional header magic: 0x{magic:x}")

    num_rva = struct.unpack_from("<I", pe_bytes, num_rva_offset)[0]
    if num_rva <= 4:
        raise VerificationError("PE file has no Certificate Table directory entry")

    cert_dir_offset = dd_offset + 4 * 8
    cert_table_offset, cert_table_size = struct.unpack_from("<II", pe_bytes, cert_dir_offset)
    if cert_table_offset == 0 or cert_table_size < 8:
        raise VerificationError("PE file is not Authenticode-signed (empty Certificate Table)")
    if cert_table_offset + cert_table_size > len(pe_bytes):
        raise VerificationError("PE Certificate Table extends past end of file")
    if cert_table_offset < opt_offset + opt_size:
        raise VerificationError("PE Certificate Table overlaps headers")

    dw_length, w_revision, w_cert_type = struct.unpack_from("<IHH", pe_bytes, cert_table_offset)
    if w_revision != 0x0200 or w_cert_type != 0x0002:
        raise VerificationError(
            f"Unsupported WIN_CERTIFICATE revision/type: 0x{w_revision:x}/0x{w_cert_type:x}"
        )
    if dw_length < 8 or dw_length > cert_table_size:
        raise VerificationError("Invalid WIN_CERTIFICATE length")
    pkcs7_raw = pe_bytes[cert_table_offset + 8 : cert_table_offset + dw_length]
    # Trim any 8-byte alignment padding after the DER ContentInfo structure.
    _, _, _, der_end = _read_tlv(pkcs7_raw, 0)
    pkcs7_der = pkcs7_raw[:der_end]

    # Compute PE Authenticode hash over all ranges excluding CheckSum, Certificate Table entry,
    # and the Certificate Table bytes themselves.
    ranges = [
        (0, checksum_offset),
        (checksum_offset + 4, cert_dir_offset),
        (cert_dir_offset + 8, cert_table_offset),
        (cert_table_offset + cert_table_size, len(pe_bytes)),
    ]
    digests: dict[str, bytes] = {}
    for oid, name in HASH_BY_OID.items():
        h = hashlib.new(name)
        for lo, hi in ranges:
            if hi > lo:
                h.update(pe_bytes[lo:hi])
        digests[oid] = h.digest()
    return pkcs7_der, digests


def parse_spc_indirect_data(spc_der: bytes) -> tuple[str, bytes]:
    """Return (digest_alg_oid, pe_digest_bytes) from SpcIndirectDataContent DER."""
    tag, cs, ce, _ = _read_tlv(spc_der, 0)
    if tag != 0x30:
        raise VerificationError("SpcIndirectDataContent is not a SEQUENCE")
    children = _iter_children(spc_der, cs, ce)
    if len(children) < 2 or children[1][0] != 0x30:
        raise VerificationError("SpcIndirectDataContent missing DigestInfo")
    # DigestInfo ::= SEQUENCE { digestAlgorithm AlgorithmIdentifier, digest OCTET STRING }
    di_children = _iter_children(spc_der, children[1][1], children[1][2])
    if len(di_children) != 2 or di_children[0][0] != 0x30 or di_children[1][0] != 0x04:
        raise VerificationError("Malformed DigestInfo in SpcIndirectDataContent")
    alg_children = _iter_children(spc_der, di_children[0][1], di_children[0][2])
    if not alg_children or alg_children[0][0] != 0x06:
        raise VerificationError("Missing DigestInfo algorithm OID")
    alg_oid = _decode_oid(spc_der[alg_children[0][1] : alg_children[0][2]])
    digest_bytes = spc_der[di_children[1][1] : di_children[1][2]]
    return alg_oid, digest_bytes


def parse_signed_data(pkcs7_der: bytes) -> dict:
    """Parse ContentInfo(SignedData) returning spc_der, encrypted_digest, tst_der, nested_sigs."""
    tag, cs, ce, _ = _read_tlv(pkcs7_der, 0)
    if tag != 0x30:
        raise VerificationError("PKCS#7 ContentInfo is not a SEQUENCE")
    ci = _iter_children(pkcs7_der, cs, ce)
    if len(ci) < 2 or ci[0][0] != 0x06 or ci[1][0] != 0xA0:
        raise VerificationError("Malformed PKCS#7 ContentInfo")
    sd_tag, sd_cs, sd_ce, _ = _read_tlv(pkcs7_der, ci[1][1])
    if sd_tag != 0x30:
        raise VerificationError("PKCS#7 SignedData is not a SEQUENCE")
    sd = _iter_children(pkcs7_der, sd_cs, sd_ce)
    if len(sd) < 4:
        raise VerificationError("Incomplete PKCS#7 SignedData")

    # encapContentInfo is sd[2]
    eci = _iter_children(pkcs7_der, sd[2][1], sd[2][2])
    if len(eci) < 2 or eci[0][0] != 0x06 or eci[1][0] != 0xA0:
        raise VerificationError("Malformed encapContentInfo")
    ec_oid = _decode_oid(pkcs7_der[eci[0][1] : eci[0][2]])
    if ec_oid != OID_SPC_INDIRECT_DATA:
        raise VerificationError(f"Unexpected eContentType OID: {ec_oid}")
    spc_offset = eci[1][1]
    spc_der = pkcs7_der[spc_offset : eci[1][2]]
    if not spc_der or spc_der[0] != 0x30:
        raise VerificationError("SpcIndirectDataContent must begin with SEQUENCE tag (0x30)")

    # PKCS#7 v1.5 Authenticode stores eContent as [0] SEQUENCE { body } while RFC 5652 CMS
    # expects [0] OCTET STRING (body). Both hash the exact same inner body bytes for
    # SignerInfo.signedAttrs.messageDigest, so flipping the outer 0x30 tag byte to 0x04
    # yields an RFC 5652 CMS SignedData without altering any signed attribute or signature.
    cms_der_buf = bytearray(pkcs7_der)
    cms_der_buf[spc_offset] = 0x04
    cms_der = bytes(cms_der_buf)

    # signerInfos is the final SET (tag 0x31) in SignedData
    signer_infos_node = sd[-1]
    if signer_infos_node[0] != 0x31:
        raise VerificationError("Missing signerInfos SET in SignedData")
    signer_infos = _iter_children(pkcs7_der, signer_infos_node[1], signer_infos_node[2])
    if not signer_infos:
        raise VerificationError("SignedData has no SignerInfo entries")

    si_node = signer_infos[0]
    si_children = _iter_children(pkcs7_der, si_node[1], si_node[2])
    encrypted_digest = None
    unauth_attrs = None
    for child_tag, c_cs, c_ce, _ in si_children:
        if child_tag == 0x04:
            encrypted_digest = pkcs7_der[c_cs:c_ce]
        elif child_tag == 0xA1:
            unauth_attrs = _iter_children(pkcs7_der, c_cs, c_ce)

    if not encrypted_digest:
        raise VerificationError("SignerInfo missing encryptedDigest")

    tst_der = None
    nested_sigs: list[bytes] = []
    for attr_tag, a_cs, a_ce, _ in unauth_attrs or []:
        if attr_tag != 0x30:
            continue
        parts = _iter_children(pkcs7_der, a_cs, a_ce)
        if len(parts) < 2 or parts[0][0] != 0x06 or parts[1][0] != 0x31:
            continue
        oid = _decode_oid(pkcs7_der[parts[0][1] : parts[0][2]])
        vals = _iter_children(pkcs7_der, parts[1][1], parts[1][2])
        if oid in (OID_MS_RFC3161_TIMESTAMP, OID_RFC3161_TIMESTAMP) and vals:
            tst_der = vals[0][3]
        elif oid == OID_NESTED_SIGNATURE:
            for v in vals:
                nested_sigs.append(v[3])

    return {
        "spc_der": spc_der,
        "cms_der": cms_der,
        "encrypted_digest": encrypted_digest,
        "tst_der": tst_der,
        "nested_sigs": nested_sigs,
    }


def parse_tst_info(tstinfo_der: bytes) -> tuple[int, str, bytes]:
    """Parse RFC 3161 TSTInfo DER returning (gen_time_epoch, imprint_alg_oid, imprint_bytes)."""
    tag, cs, ce, _ = _read_tlv(tstinfo_der, 0)
    if tag != 0x30:
        raise VerificationError("TSTInfo is not a SEQUENCE")
    children = _iter_children(tstinfo_der, cs, ce)
    if len(children) < 5:
        raise VerificationError("Incomplete TSTInfo")
    # TSTInfo ::= SEQUENCE { version, policy, messageImprint, serialNumber, genTime, ... }
    mi = children[2]
    if mi[0] != 0x30:
        raise VerificationError("TSTInfo messageImprint is not a SEQUENCE")
    mi_parts = _iter_children(tstinfo_der, mi[1], mi[2])
    if len(mi_parts) != 2 or mi_parts[0][0] != 0x30 or mi_parts[1][0] != 0x04:
        raise VerificationError("Malformed TSTInfo messageImprint")
    alg_parts = _iter_children(tstinfo_der, mi_parts[0][1], mi_parts[0][2])
    if not alg_parts or alg_parts[0][0] != 0x06:
        raise VerificationError("Malformed TSTInfo hashAlgorithm")
    alg_oid = _decode_oid(tstinfo_der[alg_parts[0][1] : alg_parts[0][2]])
    imprint = tstinfo_der[mi_parts[1][1] : mi_parts[1][2]]

    gen_node = children[4]
    if gen_node[0] != 0x18:
        raise VerificationError(f"Expected GeneralizedTime (0x18) in TSTInfo, got 0x{gen_node[0]:x}")
    gen_epoch = _decode_generalized_time(tstinfo_der[gen_node[1] : gen_node[2]])
    return gen_epoch, alg_oid, imprint


def extract_unverified_tst_gentime(tst_der: bytes) -> int:
    """Extract genTime from TimeStampToken before OpenSSL verifies it at that exact time."""
    tag, cs, ce, _ = _read_tlv(tst_der, 0)
    if tag != 0x30:
        raise VerificationError("TimeStampToken is not a SEQUENCE")
    ci = _iter_children(tst_der, cs, ce)
    if len(ci) < 2 or ci[1][0] != 0xA0:
        raise VerificationError("Malformed TimeStampToken ContentInfo")
    sd_tag, sd_cs, sd_ce, _ = _read_tlv(tst_der, ci[1][1])
    if sd_tag != 0x30:
        raise VerificationError("Malformed TimeStampToken SignedData")
    sd = _iter_children(tst_der, sd_cs, sd_ce)
    eci = _iter_children(tst_der, sd[2][1], sd[2][2])
    if len(eci) < 2 or eci[1][0] != 0xA0:
        raise VerificationError("TimeStampToken missing eContent")
    oc_tag, oc_cs, oc_ce, _ = _read_tlv(tst_der, eci[1][1])
    if oc_tag != 0x04:
        raise VerificationError("TimeStampToken eContent is not an OCTET STRING")
    gen_epoch, _, _ = parse_tst_info(tst_der[oc_cs:oc_ce])
    return gen_epoch


def _find_openssl() -> str:
    exe = shutil.which("openssl")
    if exe:
        return exe
    for candidate in sorted(Path("/nix/store").glob("*-openssl-*-bin/bin/openssl")):
        if candidate.is_file():
            return str(candidate)
    raise VerificationError("openssl binary not found in PATH")


def _run_openssl(openssl: str, args: list[str]) -> subprocess.CompletedProcess[str]:
    proc = subprocess.run([openssl, *args], text=True, capture_output=True)
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        raise VerificationError(f"openssl {args[0]} failed: {detail}")
    return proc


def verify_executable(pe_path: Path, ca_file: Path, *, openssl: str | None = None) -> dict:
    """Strictly verify PE Authenticode signature, RFC 3161 timestamp, and Microsoft signer."""
    openssl_bin = openssl or _find_openssl()
    if not pe_path.is_file():
        raise VerificationError(f"Missing PE file: {pe_path}")
    if not ca_file.is_file():
        raise VerificationError(f"Missing root CA bundle: {ca_file}")

    pe_bytes = pe_path.read_bytes()
    primary_der, pe_digests = extract_pe_authenticode(pe_bytes)
    primary_info = parse_signed_data(primary_der)

    # Try every SHA-256+ candidate (primary and any nested RFC 3161-timestamped signatures).
    candidates = [(primary_der, primary_info)]
    for nested_der in primary_info["nested_sigs"]:
        candidates.append((nested_der, parse_signed_data(nested_der)))

    sha2_candidates = []
    for sig_der, info in candidates:
        alg_oid, spc_digest = parse_spc_indirect_data(info["spc_der"])
        if alg_oid in HASH_BY_OID:
            sha2_candidates.append((sig_der, info, alg_oid, spc_digest))
    if not sha2_candidates:
        raise VerificationError("No SHA-256/384/512 Authenticode signature found")

    last_err: VerificationError | None = None
    for _sig_der, info, spc_alg_oid, spc_digest in sha2_candidates:
        try:
            return _verify_single_candidate(
                openssl_bin, ca_file, pe_digests, info, spc_alg_oid, spc_digest
            )
        except VerificationError as exc:
            last_err = exc
    assert last_err is not None
    raise last_err


def _verify_single_candidate(
    openssl_bin: str,
    ca_file: Path,
    pe_digests: dict[str, bytes],
    info: dict,
    spc_alg_oid: str,
    spc_digest: bytes,
) -> dict:
    expected_pe_digest = pe_digests[spc_alg_oid]
    if spc_digest != expected_pe_digest:
        raise VerificationError(
            f"PE Authenticode digest mismatch: signed {spc_digest.hex()} != computed {expected_pe_digest.hex()}"
        )

    tst_der = info["tst_der"]
    if not tst_der:
        raise VerificationError("Authenticode signature is missing an RFC 3161 TimeStampToken")
    claimed_ts_epoch = extract_unverified_tst_gentime(tst_der)
    if claimed_ts_epoch < 1577836800:  # 2020-01-01T00:00:00Z
        raise VerificationError(f"Timestamp predates 2020: {claimed_ts_epoch}")

    with tempfile.TemporaryDirectory(prefix="naptime-verify-") as tmpdir:
        tmp = Path(tmpdir)
        tst_path = tmp / "tst.der"
        tst_out = tmp / "tstinfo.der"
        tsa_signer_pem = tmp / "tsa_signer.pem"
        sig_path = tmp / "sig.der"
        sig_out = tmp / "spc_verified.der"
        signer_pem = tmp / "signer.pem"

        tst_path.write_bytes(tst_der)
        sig_path.write_bytes(info["cms_der"])

        # 1. Verify RFC 3161 TimeStampToken against pinned Microsoft roots at genTime.
        _run_openssl(
            openssl_bin,
            [
                "cms",
                "-verify",
                "-inform",
                "DER",
                "-in",
                str(tst_path),
                "-CAfile",
                str(ca_file),
                "-no-CApath",
                "-no-CAstore",
                "-purpose",
                "any",
                "-attime",
                str(claimed_ts_epoch),
                "-signer",
                str(tsa_signer_pem),
                "-out",
                str(tst_out),
            ],
        )
        verified_ts_epoch, imprint_oid, imprint_bytes = parse_tst_info(tst_out.read_bytes())
        if verified_ts_epoch != claimed_ts_epoch:
            raise VerificationError("Verified TSTInfo genTime did not match extracted timestamp")
        if imprint_oid not in HASH_BY_OID:
            raise VerificationError(f"Unsupported TimeStampToken hash OID: {imprint_oid}")
        computed_imprint = hashlib.new(HASH_BY_OID[imprint_oid], info["encrypted_digest"]).digest()
        if imprint_bytes != computed_imprint:
            raise VerificationError("TimeStampToken messageImprint does not match signer encryptedDigest")

        tsa_info = _run_openssl(
            openssl_bin,
            ["x509", "-in", str(tsa_signer_pem), "-noout", "-subject", "-ext", "extendedKeyUsage"],
        ).stdout
        tsa_subj = ""
        for line in tsa_info.splitlines():
            if line.startswith("subject="):
                tsa_subj = line.strip()
                break
        if "Time Stamping" not in tsa_info:
            raise VerificationError("TSA certificate lacks Time Stamping extendedKeyUsage")
        if "O=Microsoft Corporation" not in tsa_subj and "O = Microsoft Corporation" not in tsa_subj:
            raise VerificationError(f"Unexpected TSA signer organization: {tsa_subj}")

        # 2. Verify PKCS#7 Authenticode SignedData against pinned Microsoft roots at verified genTime.
        _run_openssl(
            openssl_bin,
            [
                "cms",
                "-verify",
                "-inform",
                "DER",
                "-in",
                str(sig_path),
                "-CAfile",
                str(ca_file),
                "-no-CApath",
                "-no-CAstore",
                "-purpose",
                "any",
                "-attime",
                str(verified_ts_epoch),
                "-signer",
                str(signer_pem),
                "-out",
                str(sig_out),
            ],
        )
        # Re-check PE digest from OpenSSL's verified content output (never trusting unverified bytes).
        verified_body = sig_out.read_bytes()
        # OpenSSL cms -verify emits the inner body of SpcIndirectDataContent; parse its children directly.
        children = _iter_children(verified_body, 0, len(verified_body))
        if len(children) < 2 or children[1][0] != 0x30:
            raise VerificationError("Verified SpcIndirectDataContent missing DigestInfo")
        di_children = _iter_children(verified_body, children[1][1], children[1][2])
        if len(di_children) != 2 or di_children[0][0] != 0x30 or di_children[1][0] != 0x04:
            raise VerificationError("Verified SpcIndirectDataContent has malformed DigestInfo")
        alg_children = _iter_children(verified_body, di_children[0][1], di_children[0][2])
        if not alg_children or alg_children[0][0] != 0x06:
            raise VerificationError("Verified SpcIndirectDataContent missing algorithm OID")
        v_alg_oid = _decode_oid(verified_body[alg_children[0][1] : alg_children[0][2]])
        v_digest = verified_body[di_children[1][1] : di_children[1][2]]
        if v_alg_oid != spc_alg_oid or v_digest != expected_pe_digest:
            raise VerificationError("Verified SpcIndirectDataContent digest does not match PE digest")

        # 3. Verify leaf code-signing certificate subject and EKU.
        cert_info = _run_openssl(
            openssl_bin,
            ["x509", "-in", str(signer_pem), "-noout", "-subject", "-nameopt", "RFC2253", "-ext", "extendedKeyUsage"],
        ).stdout
        subj_line = ""
        for line in cert_info.splitlines():
            if line.startswith("subject="):
                subj_line = line[len("subject=") :].strip()
                break
        if "Code Signing" not in cert_info:
            raise VerificationError("Signer certificate lacks Code Signing extendedKeyUsage")
        norm_subj = ", ".join(part.strip() for part in subj_line.split(","))
        if norm_subj not in EXPECTED_SIGNER_SUBJECTS:
            raise VerificationError(f"Unexpected code signer subject: {subj_line!r}")

    return {
        "pe_digest_algorithm": HASH_BY_OID[spc_alg_oid],
        "pe_digest": expected_pe_digest.hex(),
        "timestamp_utc": datetime.fromtimestamp(verified_ts_epoch, tz=timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "signer_subject": norm_subj,
        "tsa_subject": tsa_subj,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pe_file", type=Path, help="Path to vc_redist.x86.exe")
    parser.add_argument(
        "--ca-file",
        type=Path,
        default=Path(__file__).resolve().parent / "microsoft-authenticode-roots.pem",
        help="Pinned Microsoft Authenticode root CA PEM bundle",
    )
    args = parser.parse_args()
    try:
        result = verify_executable(args.pe_file, args.ca_file)
    except VerificationError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    print(
        f"Verified {args.pe_file.name}: {result['pe_digest_algorithm']}={result['pe_digest']} "
        f"timestamp={result['timestamp_utc']} signer={result['signer_subject']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
