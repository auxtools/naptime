import io
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

from ci import archive, changes, releases, verify_site
from ci.audit import all_failure_rules


class WorkflowTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        (self.root / "ci").mkdir()
        (self.root / "builds.txt").write_text("516.1692\n")
        (self.root / "ci/archives.sha256").write_text("original  516.1692_byond.zip\n")

    def test_backfill_and_new_channel(self):
        def fetch(name):
            if name.endswith("index.html"):
                return {
                    "index.html": b'<a href="517/">',
                    "516/index.html": b'<a href="516.1692_byond_linux.zip"><a href="516.1692_byond.zip">',
                    "517/index.html": b'<a href="517.1693_byond.zip"><a href="../other.zip">',
                }[name]
            self.assertIn(name, ["516/516.1692_byond_linux.zip", "517/517.1693_byond.zip"])
            buf = io.BytesIO()
            with zipfile.ZipFile(buf, "w") as archive:
                for exe in ("dm.exe", "dd.exe", "DreamMaker", "DreamDaemon"):
                    archive.writestr("byond/bin/" + exe, b"example")
            return buf.getvalue()

        self.assertEqual(releases.update(self.root, "517.1693", fetch), ["517.1693_byond.zip"])
        self.assertEqual(releases.update(self.root, fetch=fetch), ["516.1692_byond_linux.zip"])
        self.assertEqual(releases.update(self.root, fetch=fetch), [])
        self.assertIn("original  516.1692_byond.zip", (self.root / "ci/archives.sha256").read_text())
        self.assertEqual((self.root / "builds.txt").read_text(), "516.1692\n517.1693\n")
        with self.assertRaises(ValueError):
            releases.update(self.root, "517.1694", fetch)

    def test_skip_windows(self):
        for reason, inside, outside in [
            ("requires 516", "515.1647", "516.1648"),
            ("unsafe copy before 516.1681", "516.1680", "516.1681"),
            ("516.1668-1672 call deref compile error", "516.1672", "516.1667"),
            ("label rejected on 516.1690 through 516.1692", "516.1691", "516.1693"),
            ("compiler hang on 516.1691", "516.1691", "516.1692"),
            ("file import can crash on 516", "516.1692", "517.1693"),
            ("unsafe keyword type-path runtime calls on 515.1637 through 516.1694 (6 compiled, 0 rejected)", "515.1637", "516.1695"),
            ("unsafe keyword type-path runtime calls on 515.1637 through 516.1694 (6 compiled, 0 rejected)", "516.1665", "516.1695"),
            ("unsafe keyword type-path runtime calls on 515.1637 through 516.1694 (6 compiled, 0 rejected)", "516.1694", "516.1695"),
            ("compiler crashes above 65535 list initializers on Windows 515.1637 through 516.1694", "515.1637", "516.1695"),
            ("compiler crashes above 65535 list initializers on Windows 515.1637 through 516.1694", "516.1694", "516.1695"),
            ("unsafe alist xor on 516.1648 through 516.1694", "516.1648", "516.1695"),
            ("unsafe alist xor on 516.1648 through 516.1694", "516.1694", "516.1695"),
            ("mutable_appearance list assignment can crash on exit before 516.1694", "516.1693", "516.1694"),
            ("unsafe map resize on Windows 516.1678", "516.1678", "516.1679"),
        ]:
            with self.subTest(reason=reason):
                self.assertFalse(changes.stale_skip(inside, reason))
                self.assertTrue(changes.stale_skip(outside, reason))
        self.assertFalse(changes.stale_skip("516.1692", "requires Linux"))

    def test_transitions(self):
        data = dict(versions=[f"516.{i}" for i in range(1685, 1693)],
                    messages=["requires 516.1688"], cases=[dict(id="example")],
                    platforms=dict(linux=dict(missing=["516.1688"],
                                              results=[dict(runs="bbpssbxe", details={"0": [4]})])))
        self.assertEqual([row[2:5] for row in changes.transitions(data)], [
            ("", "516.1685", "first observed failure"),
            ("516.1686", "516.1687", "fix"),
            ("516.1687", "516.1689", "review skip"),
            ("516.1687", "516.1689", "regression"),
            ("516.1689", "516.1690", "runnable with known failure"),
            ("516.1690", "516.1691", "unexpected pass"),
            ("516.1690", "516.1691", "fix"),
            ("516.1691", "516.1692", "regression"),
        ])
        (self.root / "compat").mkdir()
        (self.root / "isolated").mkdir()
        (self.root / "compat/known.dm").write_text(
            '/proc/known_failures(id)\n    switch(id)\n        if("example", "removed")\n            return list("x")\n')
        (self.root / "isolated/test.dme").write_text(
            '/proc/known_failures(id)\n    return list("y")\n/world/New()\n    test("isolated", /proc/check)\n')
        rules = all_failure_rules(self.root)
        self.assertEqual(set(rules), {"example", "removed", "isolated"})
        self.assertEqual(changes.unused(data, rules), ["isolated", "removed"])

    def test_support_boundaries(self):
        data = dict(versions=[f"516.{i}" for i in range(1683, 1693)], messages=[], cases=[dict(id="example")],
                    platforms=dict(linux=dict(missing=[], results=[dict(runs="uap-sapuup")])))
        self.assertEqual([row[2:5] for row in changes.transitions(data)], [
            ("516.1683", "516.1685", "new support"),
            ("516.1685", "516.1687", "regression"),
            ("516.1687", "516.1689", "fix"),
            ("516.1689", "516.1690", "lost support"),
            ("516.1691", "516.1692", "new support"),
        ])

    def test_history_index(self):
        index = archive.history_index(["history/516.1691-1-1.html", "history/516.1692-9-1.html",
                                       "history/516.1692-10-1.html", "history/index.html", "index.html"])
        self.assertLess(index.index("10-1"), index.index("9-1"))
        self.assertLess(index.index("9-1"), index.index("516.1691"))
        with self.assertRaisesRegex(ValueError, "Unexpected archive"):
            archive.history_index(["history/unrelated.html"])

    @patch("ci.verify_site.time.sleep")
    @patch("ci.verify_site.subprocess.run")
    def test_verify_history(self, fetch, sleep):
        pages = {"/index.html": b"now", "/history/index.html": b"links",
                 "/history/516.1692-123-1.html": b"now"}
        fetch.side_effect = [subprocess.CompletedProcess([], 0, page)
                             for page in (b"now", b"stale", b"now", b"links")]
        verify_site.verify(pages)
        self.assertEqual([call.args[0][-1] for call in fetch.call_args_list],
                         [verify_site.SITE + path for path in ("", "history/", "history/516.1692-123-1",
                                                          "history/")])
        sleep.assert_called_once()

    @patch.dict("os.environ", GITHUB_REPOSITORY="example/naptime", GITHUB_SHA="abc")
    @patch("ci.archive.api")
    def test_recovery(self, api):
        run = dict(path=".github/workflows/test.yml", head_branch="main", event="workflow_dispatch",
                   head_repository=dict(full_name="example/naptime"), head_sha="abc", run_attempt=2)
        report = '<script id="results" type="application/json">{"revision":"abc","versions":["516.1692"]}</script>'
        jobs = [dict(name=f"test ({os}, {i})", conclusion="success")
                for os in ("linux", "wine", "windows") for i in range(6)]
        with patch.dict("os.environ", GITHUB_SHA="rewritten"):
            api.side_effect = [run, dict(status="diverged")]
            with self.assertRaisesRegex(ValueError, "outside main history"):
                archive.verify("123", report)
        api.side_effect = [run, dict(jobs=jobs)]
        with self.assertRaisesRegex(ValueError, "Incomplete matrix"):
            archive.verify("123", report)
        jobs.append(dict(name="report", conclusion="success"))
        for event in ("push", "workflow_dispatch"):
            api.side_effect = [dict(run, event=event), dict(jobs=jobs)]
            self.assertEqual(archive.verify("123", report), ("516.1692", "abc", 2))
        # Current-HEAD run must reject missing or failed parts 4 and 5
        for bad_name in ("test (linux, 4)", "test (wine, 5)"):
            failed_jobs = [dict(j, conclusion="failure") if j["name"] == bad_name else j for j in jobs]
            api.side_effect = [run, dict(jobs=failed_jobs)]
            with self.assertRaisesRegex(ValueError, "Incomplete matrix"):
                archive.verify("123", report)
            missing_jobs = [j for j in jobs if j["name"] != bad_name]
            api.side_effect = [run, dict(jobs=missing_jobs)]
            with self.assertRaisesRegex(ValueError, "Incomplete matrix"):
                archive.verify("123", report)
        # Current-HEAD run with only 4 parts must be rejected
        jobs_4 = [dict(name=f"test ({os}, {i})", conclusion="success")
                  for os in ("linux", "wine", "windows") for i in range(4)] + [dict(name="report", conclusion="success")]
        api.side_effect = [run, dict(jobs=jobs_4)]
        with self.assertRaisesRegex(ValueError, "Incomplete matrix"):
            archive.verify("123", report)
        # Historical 4-part run on an ancestor of main remains accepted, while failed part 5 on ancestor is rejected
        with patch.dict("os.environ", GITHUB_SHA="newer"):
            api.side_effect = [run, dict(status="ahead"), dict(jobs=jobs_4)]
            self.assertEqual(archive.verify("123", report), ("516.1692", "abc", 2))
            failed_5 = [dict(j, conclusion="failure") if j["name"] == "test (wine, 5)" else j for j in jobs]
            api.side_effect = [run, dict(status="ahead"), dict(jobs=failed_5)]
            with self.assertRaisesRegex(ValueError, "Incomplete matrix"):
                archive.verify("123", report)
        api.side_effect = [dict(run, event="pull_request")]
        with self.assertRaisesRegex(ValueError, "Expected the naptime workflow"):
            archive.verify("123", report)
        api.side_effect = [run, dict(jobs=jobs)]
        with self.assertRaisesRegex(ValueError, "does not match"):
            archive.verify("123", report.replace("abc", "def"))


class ArchiveTests(unittest.TestCase):
    def git(self, *args, cwd=None):
        return subprocess.check_output(["git", *args], cwd=cwd or self.site, text=True).strip()

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.remote = self.root / "remote.git"
        self.site = self.root / "site"
        self.git("init", "-q", "--bare", "-b", "reports", str(self.remote), cwd=self.root)
        self.git("init", "-q", "-b", "reports", str(self.site), cwd=self.root)
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.org",
                 "commit", "--allow-empty", "-qm", "Empty archive")
        self.git("remote", "add", "origin", self.remote.as_uri())
        self.git("push", "-q", "origin", "reports")
        self.initial = self.git("rev-parse", "HEAD")
        self.verify = patch("ci.archive.verify", return_value=("516.1692", "abc", 2))
        self.check = self.verify.start()
        self.addCleanup(self.verify.stop)

    def test_first_report_and_retry(self):
        sha = archive.archive("123", "first", self.site)
        self.assertEqual(self.git("rev-parse", "reports", cwd=self.remote), sha)
        self.assertEqual(self.git("rev-parse", "HEAD^"), self.initial)
        self.assertEqual(self.git("ls-tree", "-r", "--name-only", "HEAD").splitlines(),
                         ["history/516.1692-123-2.html", "history/index.html", "index.html"])
        self.assertEqual(self.git("show", "reports:index.html", cwd=self.remote), "first")
        self.assertEqual(archive.archive("123", "first", self.site), sha)
        with self.assertRaisesRegex(ValueError, "differs"):
            archive.archive("123", "changed", self.site)
        second = archive.archive("124", "second", self.site)
        self.assertEqual(self.git("rev-parse", "HEAD^"), sha)
        self.assertEqual(self.git("show", "HEAD:history/516.1692-123-2.html"), "first")
        self.assertEqual(self.git("show", "HEAD:history/index.html").count("<li>"), 2)
        with self.assertRaisesRegex(ValueError, "different report"):
            archive.archive("123", "first", self.site)
        with self.assertRaisesRegex(ValueError, "newer run"):
            archive.archive("122", "stale", self.site)
        self.check.return_value = ("516.1692", "abc", 1)
        with self.assertRaisesRegex(ValueError, "newer run"):
            archive.archive("124", "stale", self.site)
        self.assertEqual(self.git("rev-parse", "reports", cwd=self.remote), second)

    def test_concurrent_publish(self):
        other = self.root / "other"
        self.git("clone", "-q", "--depth=1", self.remote.as_uri(), str(other))
        winner = archive.archive("124", "new", self.site)
        with self.assertRaisesRegex(RuntimeError, "git push failed"):
            archive.archive("123", "old", other)
        self.assertEqual(self.git("rev-parse", "reports", cwd=self.remote), winner)

    def test_wrong_branch_and_dirty_checkout(self):
        self.git("switch", "-qc", "main")
        with self.assertRaisesRegex(ValueError, "reports branch"):
            archive.archive("123", "report", self.site)
        self.git("switch", "-q", "reports")
        (self.site / "index.html").write_text("local edit")
        with self.assertRaisesRegex(ValueError, "clean reports"):
            archive.archive("123", "report", self.site)
        self.assertEqual(self.git("rev-parse", "reports", cwd=self.remote), self.initial)
