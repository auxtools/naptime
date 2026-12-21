source isolated/checks.sh
cd isolated/diagnostics
compile control.dme
version=$(sed -n 's/^DM compiler version \([0-9.]*\).*/\1/p' log)
if [[ $status != 0 || ! -f control.dmb || -z $version || (-n $build && $version != "$build") ]]; then
    cat log
    exit 2
fi
echo "naptime  DM $version"
number=${version#*.}
probe() {
    local first=$2 expected=$3 report=${4:-}
    select_case "compiler/diagnostic/$1" "$report" || return 0
    if ((number < first)) && [[ $1 == implied || $1 == optimize || $1 == macro_astype* || $1 == pragma_compat ]]; then
        record UNSUPPORTED "requires 516.$first"
        return
    fi
    if ((number < first)) && [[ $1 == void || $1 == cli || $1 == style || $1 == page || $1 == css_unit ]]; then
        record SKIP "unsafe before 516.$first"
        return
    fi
    if ((number == 1691)) && [[ $1 == safe_pre_inc_warn || $1 == safe_post_dec_warn ]]; then
        record SKIP "compiler hangs on 516.1691"
        return
    fi
    if [[ ( $1 == executor || $1 == executor_args || $1 == abs_path ) && $platform != linux ]]; then
        record UNAVAILABLE "requires Linux"
        return
    fi
    if [[ $1 == locked ]]; then
        source ../locked.sh
        return
    fi
    if [[ $1 == inode ]]; then
        if [[ $platform != linux ]] || ! command -v unshare >/dev/null; then
            record UNAVAILABLE "requires Linux user namespaces"
            return
        fi
        mkdir inode
        status=0
        timeout -k 2 30 bash ../inode.sh "${compiler[@]}" > log 2>&1 || status=$?
        if [[ $status == 77 ]] || grep -Eq '^unshare: (unshare failed:|write failed /proc/self/(uid|gid)_map:)' log; then
            record UNAVAILABLE "requires private overlay mount"
        elif ! grep -q '^inode [0-9]' log || ! grep -Fq "DM compiler version $version" log; then
            cat log
            exit 2
        elif [[ $status == 0 ]]; then
            if ((number < first)); then record XPASS; else record PASS; fi
        elif [[ $status == 255 ]] && ((number < first)) && grep -Fxq 'inode.dme does not exist.' log; then
            record XFAIL "inode.dme does not exist."
        else
            cat log
            exit 2
        fi
        return
    fi
    if [[ $1 == cli ]]; then compile -clean
    elif [[ $1 == max_errors ]]; then compile -max_errors 2 max_errors.dme
    elif [[ $1 == abs_path ]]; then compile "$PWD/abs_path.dme"
    elif [[ $1 == w6a_xml_* ]]; then compile -o "$1.dme"
    elif [[ $1 == w6a_full_paths_indent ]]; then
        mkdir -p w6a_full_paths_sub
        printf '/datum/fp_indent_test\n\tvar\n\t \tproc/bad()\n\t\t\treturn 1\n' > w6a_full_paths_sub/bad_indent.dm
        compile -full_paths "$1.dme"
    elif [[ $1 == w6a_mixed_eol_new ]]; then
        printf '/datum/eol_test\r\n\tvar/mob/user\r\n\tvar/datum/src_object\r\n\tNew(mob/u, datum/s)\n\t\tsrc.user = u\r\n\t\tsrc.src_object = s\r\n\t\t..()\r\nvar/global_after_eol = 1\r\n/proc/use_eol()\r\n\tvar/datum/eol_test/e = new /datum/eol_test(null, null)\r\n\treturn global_after_eol + istype(e)\r\n' > w6a_mixed_eol_new.dme
        compile "$1.dme"
    else compile "$1.dme"; fi
    if (( status == 124 || status >= 128 && status != 255 )); then
        cat log
        exit 2
    fi
    local result=FAIL reason=
    case $1 in
        pragma_ignore|pragma_compat)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq "$1.dme:$expected" log && grep -Fq '0 errors, 1 warning' log; then result=PASS; fi ;;
        pragma_lint)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '3:warning (init_proc): items:' log &&
               grep -Fq '4:warning (frequent_call): New:' log && grep -Fq '0 errors, 2 warnings' log; then result=PASS; fi ;;
        pragma_multi|pragma_inherit|pragma_lib)
            local warning
            case $1 in
                pragma_multi) warning='pragma_multi.dme:8:warning (unused_var): downgraded_var:' ;;
                pragma_inherit) warning='pragma_inherit.dme:6:warning (unused_var): warn_after:' ;;
                pragma_lib) warning='pragma_lib_inner.dme:2:warning (unused_var): warn_in_lib:' ;;
            esac
            if [[ $status == 0 || $status == 255 ]] && grep -Fq "$expected" log &&
               grep -Fq "$warning" log && grep -Fq '1 error, 1 warning' log; then result=PASS; fi ;;
        duplicate_def)
            if [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq 'duplicate_def.dme:3:error: final: duplicate definition' log; then
                if grep -Fxq "$1.dme:$expected" log && grep -Fq '2 errors, 0 warnings' log; then
                    if ((number < first)); then result=XPASS; else result=PASS; fi
                elif ((number < first)) && grep -Fq '1 error, 0 warnings' log; then result=XFAIL; fi
            fi ;;
        static_unused|static_local_read|static_local_write|static_var_used_local)
            if [[ $status == 0 && -s $1.dmb ]]; then
                if grep -Fq '0 errors, 0 warnings' log; then result=XPASS
                elif grep -Fxq "$1.dme:$expected" log && grep -Fq '0 errors, 1 warning' log; then result=XFAIL; fi
            fi ;;
        path_operator|indent|indent_control|for_dot_newline|builtin_type|global_as_value|call_number_paren|dup_param|proc_invalid_modifier|proc_invalid_modifier_static|proc_invalid_modifier_const)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fq "$1.dme:$expected" log && grep -Eq '[12] errors?, 0 warnings' log; then result=XPASS; fi ;;
        param_dotted|param_call|param_double_call|param_world_member)
            local param_tok
            case $1 in
                param_dotted) param_tok='a\.b\.c\.d|\.' ;;
                param_call) param_tok='src\.Login\(\)|src\.Login|\.|[()]' ;;
                param_double_call) param_tok='src\.Move\(\)\(\)|src\.Move\(\)|src\.Move|\.|[()]' ;;
                param_world_member) param_tok='world\.contents|\.' ;;
            esac
            local param_re="^$1\\.dme:1:error: ((${param_tok}): (bad argument definition|invalid (argument|parameter)( name| definition)?|unexpected token|missing comma ',' or right-paren '\\)')|bad argument definition|invalid (argument|parameter)( name| definition)?)$"
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && {
                match_diagnostics_re "$1" '1 error, 0 warnings' "$param_re" ||
                { match_diagnostics_re "$1" '2 errors, 0 warnings' "$param_re" "$param_re" && diagnostics_are_distinct log; }
            }; then
                result=XPASS
            fi ;;
        call_number)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log && grep -Fq '0 errors, 1 warning' log; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fq "$1.dme:2:error" log; then result=XPASS; fi ;;
        if_long_macro)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log &&
               grep -Fxq "$1.dme:8:error: unexpected token: HING" log && grep -Fq '2 errors, 0 warnings' log; then
                result=XFAIL
            fi ;;
        parent_root_new)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               grep -Fxq 'error: compiler passed out (please report this bug)' log &&
               grep -Fxq "$1.dme:1:error: foobar:  compile failed (possible infinite cross-reference loop)" log &&
               grep -Fxq "$1.dme:3:error: parent_type:  compile failed (possible infinite cross-reference loop)" log &&
               grep -Fxq "$1.dme:3:error: /:  compile failed (possible infinite cross-reference loop)" log &&
               grep -Fq '3 errors, 0 warnings' log; then
                result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log && ! grep -Fq 'compiler passed out' log; then
                result=XPASS
            fi ;;
        div_space|div_var)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then
                if ((number < first)); then result=XPASS; else result=PASS; fi
            elif [[ $status == 255 && ! -s $1.dmb ]] && ((number < first)) && grep -Fxq "$1.dme:$expected" log; then
                result=XFAIL
            fi ;;
        macro_chain)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then
                result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log && grep -Fq '4 errors, 0 warnings' log; then
                result=XFAIL
            fi ;;
        dup_local_new|dup_loop_new|dup_local_global_atom|dup_local_param)
            if [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log &&
               grep -Fq ': previous definition' log && grep -Fq '2 errors, 0 warnings' log; then
                result=PASS
            fi ;;
        static_implicit_var)
            if [[ ( $status == 255 || $status == 1 ) && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log &&
               grep -Fxq 'error: invalid variable' log && grep -Fq '2 errors, 0 warnings' log; then
                result=PASS
            fi ;;
        proc_in_var_space)
            if [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log &&
               grep -Fxq "$1.dme:4:error: inconsistent indentation" log && grep -Fq '2 errors, 0 warnings' log; then
                result=PASS
            fi ;;
        max_errors)
            local primary_count
            primary_count=$(grep -c -E '^max_errors\.dme:[0-9]+:error:' log || true)
            if [[ ( $status == 255 || $status == 1 || ( $platform == windows && ${#launcher[@]} == 0 && $status == 127 ) ) && ! -s max_errors.dmb && $primary_count == 2 ]] &&
               grep -Fxq 'max_errors.dme:2:error: returnmissing_var_one: undefined var' log &&
               grep -Fxq 'max_errors.dme:4:error: returnmissing_var_two: undefined var' log &&
               grep -Fq 'Suppressing further errors after 2' log &&
               grep -Fq 'max_errors.dmb - 2 errors, 0 warnings' log &&
               grep -Fq '(max count reached)' log; then
                result=PASS
            fi ;;
        use_before_decl)
            if [[ ( $status == 255 || $status == 1 || ( $platform == windows && ( $status == 0 || ( ${#launcher[@]} == 0 && $status == 127 ) ) ) ) && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 2 warnings' \
                   "$1.dme:$expected" \
                   'use_before_decl.dme:3:warning (var_before_def): x: definition is here' \
                   'error: invalid variable'; then
                result=PASS
            fi ;;
        w6c_member_before_local)
            if [[ ( $status == 255 || $status == 1 || ( $platform == windows && ( $status == 0 || ( ${#launcher[@]} == 0 && $status == 127 ) ) ) ) && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 2 warnings' \
                   "$1.dme:$expected" \
                   'w6c_member_before_local.dme:5:warning (var_before_def): val: definition is here' \
                   'error: invalid variable'; then
                result=PASS
            fi ;;
        directive_quote|safe_call_wrong_type)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                result=PASS
            fi ;;
        direct_call_wrong_type)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 1 warning' \
                   "$1.dme:$expected" \
                   'direct_call_wrong_type.dme:4:warning (unused_var): o: variable defined but not used'; then
                result=PASS
            fi ;;
        banner_green_scope)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               grep -Fxq "$1.dme:5:error: type::paint_color:  compile failed (possible infinite cross-reference loop)" log &&
               grep -Fxq "$1.dme:8:error: type::paint_color:  compile failed (possible infinite cross-reference loop)" log &&
               grep -Fxq "$1.dme:$expected" log && grep -Fq '3 errors, 0 warnings' log; then result=XFAIL; fi ;;
        banner_green_scope_control|newlist_subtype_before)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=PASS; fi ;;
        newlist_subtype_after)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log && grep -Fq '1 error, 0 warnings' log; then result=XFAIL; fi ;;
        colon_cross_branch_var)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 1 warning' \
                   "$1.dme:$expected" \
                   'colon_cross_branch_var.dme:5:warning (unused_var): other_typed: variable defined but not used'; then
                result=XFAIL
            fi ;;
        vars_same_name_as_next_type|self_modified_type)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                result=XFAIL
            fi ;;
        scope_chain|loop_label|macro_astype|macro_astype_dot|macro_space|xref|static_initial)
            local expect_error=1
            if [[ $1 == loop_label && ( $number -lt 1690 || $number -ge 1693 ) ]]; then expect_error=0; fi
            if [[ $1 == scope_chain && $number -ge $first ]]; then expect_error=0; fi
            if [[ $1 == macro_space && $number -lt 1641 ]]; then expected='5:error: unrecognized token'; fi
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then
                if ((expect_error)); then result=XPASS; else result=PASS; fi
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log && grep -Fq '1 error, 0 warnings' log; then
                if ((expect_error)); then result=XFAIL; fi
            fi ;;
        implied|optimize)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then
                result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log; then
                if [[ $1 == optimize ]] && grep -Fq '1 error, 0 warnings' log; then
                    result=XFAIL
                elif [[ $1 == implied ]] && grep -Fxq 'implied.dme:2:error: value: unknown variable type' log && grep -Fq '2 errors, 0 warnings' log; then
                    result=XFAIL
                fi
            fi ;;
        css|io_no_parent|call_string|atom_click_control|safe_pre_inc_warn|safe_post_dec_warn|abs_path)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=PASS; fi ;;
        w6a_initial_const_var|w6a_initial_builtin_const|w6a_local_var_message_call|w6a_local_var_output_join|w6a_local_var_output_join_interp|w6a_atom_cross_override|w6a_modified_mob_world_new|w6a_subproject_include_dmf|w6a_linux_rel_include_underscore|w6a_global_proc_override_order|w6a_debug_identifier_if|w6a_paren_ternary_no_warn|w6a_dm_interface_control|w6a_set_leading_control|w6a_for_space_var_control|w6a_abs_label_normal_control|w6a_nested_define_control|w6b_builtin_named_control|w6b_color_member_call|w6c_colon_world_control|w6c_seq_catch_renamed|w6c_named_verb_control|w6c_valid_parent_control|w6c_dmm_valid_key)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=PASS; fi ;;
        w6a_mixed_eol_new)
            if [[ $status == 0 && -s $1.dmb ]]; then
                if (( number == 1638 )); then
                    if match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:7:warning (empty_parent): ..: ..() calls an empty parent proc"; then result=PASS; fi
                elif match_diagnostics "$1" '0 errors, 0 warnings'; then
                    result=PASS
                fi
            fi ;;
        w6a_waitfor_child_true)
            if [[ $status == 0 && -s $1.dmb ]]; then
                if match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
                elif match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:$expected"; then result=XFAIL; fi
            fi ;;
        w6a_macro_curly_braces_arg|w6a_anon_type_const_var|w6a_empty_var_then_ternary|w6a_nested_define_indent|w6a_modified_mob_login|w6b_define_member_dot|w6b_inline_if_spawn|w6b_space_sep_order|w6b_nonexistent_type_colon|w6c_kw_global_sub_ovr|w6c_kw_static_sub_ovr)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then result=XFAIL; fi ;;
        w6a_macro_closing_brace_indent)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:8:error: inconsistent indentation or extra '}'"; then
                result=XFAIL
            fi ;;
        w6a_xml_list_override)
            if [[ $status == 0 && ! -s $1.dmb ]]; then
                result=$("${PYTHON:-python3}" - log "$1" "$version" <<'PY'
import re, sys, xml.etree.ElementTree as ET
text = open(sys.argv[1], encoding="utf-8", errors="replace").read().replace("\r\n", "\n").replace("\r", "\n")
fixture, want_ver = sys.argv[2], sys.argv[3]
if any(l.startswith(("BUG:", "runtime error:")) for l in text.splitlines()):
    print("FAIL"); sys.exit(0)
xml_start = text.find("<?xml")
dm_start = text.find("<dm>")
if dm_start < 0:
    print("FAIL"); sys.exit(0)
head_end = xml_start if (0 <= xml_start < dm_start) else dm_start
banner_re = re.compile(r"DM compiler version ([0-9]+(?:\.[0-9]+)+)")
load_re = re.compile(rf"loading (?:(?:[A-Za-z]:)?[^:\n]*[/\\])?{re.escape(fixture)}\.dme")
banners = 0
for line in text[:head_end].splitlines():
    s = line.strip()
    if not s:
        continue
    m = banner_re.fullmatch(s)
    if m:
        banners += 1
        if banners > 1 or (want_ver and m.group(1) != want_ver):
            print("FAIL"); sys.exit(0)
    elif not load_re.fullmatch(s):
        print("FAIL"); sys.exit(0)
if 0 <= xml_start < dm_start:
    decl_end = text.find("?>", xml_start)
    if decl_end < 0 or decl_end >= dm_start or text[decl_end + 2:dm_start].strip():
        print("FAIL"); sys.exit(0)
dm_end = text.find("</dm>", dm_start)
if dm_end < 0 or text[dm_end + 5:].strip():
    print("FAIL"); sys.exit(0)
try:
    root = ET.fromstring(text[head_end:dm_end + 5])
except ET.ParseError:
    print("FAIL"); sys.exit(0)
if root.tag != "dm":
    print("FAIL"); sys.exit(0)
def find_unique(parent, tag, name):
    if parent is None:
        return None
    matches = [el for el in parent.findall(tag) if (el.text or "").strip() == name]
    return matches[0] if len(matches) == 1 else None
def unique_val(var_el):
    if var_el is None or len(var_el) != 1 or var_el[0].tag != "val":
        return None
    if (var_el[0].tail or "").strip():
        return None
    return var_el[0]
def unique_list(var_el):
    val = unique_val(var_el)
    if val is None or (val.text or "").strip() != "" or len(val) != 1 or val[0].tag != "list":
        return None
    if (val[0].tail or "").strip():
        return None
    lst = val[0]
    if (lst.text or "").strip() != "list":
        return None
    if any(c.tag != "item" or (c.tail or "").strip() for c in lst):
        return None
    return lst
def has_expected_list(var_el):
    lst = unique_list(var_el)
    if lst is None:
        return False
    items = list(lst)
    if len(items) != 4:
        return False
    if len(items[0]) != 0 or (items[0].text or "").strip() != "/atom":
        return False
    if len(items[1]) != 0 or (items[1].text or "").strip() != "/atom/movable":
        return False
    if len(items[2]) != 1 or items[2][0].tag != "val" or len(items[2][0]) != 0:
        return False
    if (items[2][0].tail or "").strip() or (items[2].text or "").strip() != '"honk"' or (items[2][0].text or "").strip() != "2":
        return False
    t3 = (items[3].text or "").strip()
    if len(items[3]) == 0:
        return t3 == "list"
    if len(items[3]) == 1 and items[3][0].tag == "list":
        nested = items[3][0]
        return t3 in ("", "list") and not (nested.tail or "").strip() and (nested.text or "").strip() in ("", "list") and len(nested) == 0
    return False
datum = find_unique(root, "object", "datum")
fresh = find_unique(datum, "object", "xl_fresh")
base = find_unique(datum, "object", "xl_base")
sub = find_unique(base, "object", "sub")
if not has_expected_list(find_unique(fresh, "var", "items")):
    print("FAIL"); sys.exit(0)
base_lst = unique_list(find_unique(base, "var", "items"))
if base_lst is None or len(base_lst) != 0:
    print("FAIL"); sys.exit(0)
sub_var = find_unique(sub, "var", "items")
if has_expected_list(sub_var):
    print("XPASS")
else:
    val = unique_val(sub_var)
    if val is not None and len(val) == 0 and (val.text or "").strip() == '/atom/atom/movable"honk"2':
        print("XFAIL")
    else:
        print("FAIL")
PY
                )
            fi ;;
        w6a_xml_const_expr)
            if [[ $status == 0 && ! -s $1.dmb ]]; then
                result=$("${PYTHON:-python3}" - log "$1" "$version" <<'PY'
import re, sys, xml.etree.ElementTree as ET
text = open(sys.argv[1], encoding="utf-8", errors="replace").read().replace("\r\n", "\n").replace("\r", "\n")
fixture, want_ver = sys.argv[2], sys.argv[3]
if any(l.startswith(("BUG:", "runtime error:")) for l in text.splitlines()):
    print("FAIL"); sys.exit(0)
xml_start = text.find("<?xml")
dm_start = text.find("<dm>")
if dm_start < 0:
    print("FAIL"); sys.exit(0)
head_end = xml_start if (0 <= xml_start < dm_start) else dm_start
banner_re = re.compile(r"DM compiler version ([0-9]+(?:\.[0-9]+)+)")
load_re = re.compile(rf"loading (?:(?:[A-Za-z]:)?[^:\n]*[/\\])?{re.escape(fixture)}\.dme")
banners = 0
for line in text[:head_end].splitlines():
    s = line.strip()
    if not s:
        continue
    m = banner_re.fullmatch(s)
    if m:
        banners += 1
        if banners > 1 or (want_ver and m.group(1) != want_ver):
            print("FAIL"); sys.exit(0)
    elif not load_re.fullmatch(s):
        print("FAIL"); sys.exit(0)
if 0 <= xml_start < dm_start:
    decl_end = text.find("?>", xml_start)
    if decl_end < 0 or decl_end >= dm_start or text[decl_end + 2:dm_start].strip():
        print("FAIL"); sys.exit(0)
dm_end = text.find("</dm>", dm_start)
if dm_end < 0 or text[dm_end + 5:].strip():
    print("FAIL"); sys.exit(0)
try:
    root = ET.fromstring(text[head_end:dm_end + 5])
except ET.ParseError:
    print("FAIL"); sys.exit(0)
if root.tag != "dm":
    print("FAIL"); sys.exit(0)
root_vars = {}
for el in root.findall("var"):
    name = (el.text or "").strip()
    if name in root_vars or len(el) != 1 or el[0].tag != "val" or len(el[0]) != 0 or (el[0].tail or "").strip():
        print("FAIL"); sys.exit(0)
    root_vars[name] = (el[0].text or "").strip()
if root_vars.get("xl_one") != "1" or root_vars.get("xl_two") != "2":
    print("FAIL"); sys.exit(0)
vt = root_vars.get("xl_sum", "")
if vt == "3" or vt.replace(" ", "") == "xl_one+xl_two":
    print("XPASS")
elif vt == "xl_onexl_two":
    print("XFAIL")
else:
    print("FAIL")
PY
                )
            fi ;;
        w6a_xml_image_sub_global)
            if [[ $status == 0 && ! -s $1.dmb ]]; then
                result=$("${PYTHON:-python3}" - log "$1" "$version" <<'PY'
import re, sys, xml.etree.ElementTree as ET
text = open(sys.argv[1], encoding="utf-8", errors="replace").read().replace("\r\n", "\n").replace("\r", "\n")
fixture, want_ver = sys.argv[2], sys.argv[3]
if any(l.startswith(("BUG:", "runtime error:")) for l in text.splitlines()):
    print("FAIL"); sys.exit(0)
xml_start = text.find("<?xml")
dm_start = text.find("<dm>")
if dm_start < 0:
    print("FAIL"); sys.exit(0)
head_end = xml_start if (0 <= xml_start < dm_start) else dm_start
banner_re = re.compile(r"DM compiler version ([0-9]+(?:\.[0-9]+)+)")
load_re = re.compile(rf"loading (?:(?:[A-Za-z]:)?[^:\n]*[/\\])?{re.escape(fixture)}\.dme")
banners = 0
for line in text[:head_end].splitlines():
    s = line.strip()
    if not s:
        continue
    m = banner_re.fullmatch(s)
    if m:
        banners += 1
        if banners > 1 or (want_ver and m.group(1) != want_ver):
            print("FAIL"); sys.exit(0)
    elif not load_re.fullmatch(s):
        print("FAIL"); sys.exit(0)
if 0 <= xml_start < dm_start:
    decl_end = text.find("?>", xml_start)
    if decl_end < 0 or decl_end >= dm_start or text[decl_end + 2:dm_start].strip():
        print("FAIL"); sys.exit(0)
dm_end = text.find("</dm>", dm_start)
if dm_end < 0 or text[dm_end + 5:].strip():
    print("FAIL"); sys.exit(0)
try:
    root = ET.fromstring(text[head_end:dm_end + 5])
except ET.ParseError:
    print("FAIL"); sys.exit(0)
if root.tag != "dm":
    print("FAIL"); sys.exit(0)
def collect_scalar_vars(parent):
    out = {}
    for el in parent.findall("var"):
        name = (el.text or "").strip()
        if name in out or len(el) != 1 or el[0].tag != "val" or len(el[0]) != 0 or (el[0].tail or "").strip():
            return None
        out[name] = (el[0].text or "").strip()
    return out
root_vars = collect_scalar_vars(root)
if root_vars is None or root_vars.get("xl_noslash") != '"ok2"':
    print("FAIL"); sys.exit(0)
imgs = [el for el in root.findall("object") if (el.text or "").strip() == "image"]
if len(imgs) > 1:
    print("FAIL"); sys.exit(0)
img = imgs[0] if len(imgs) == 1 else None
honks = [el for el in img.findall("object") if (el.text or "").strip() == "xl_honk"] if img is not None else []
if len(honks) > 1:
    print("FAIL"); sys.exit(0)
honk = honks[0] if len(honks) == 1 else None
honk_vars = collect_scalar_vars(honk) if honk is not None else {}
if honk_vars is None:
    print("FAIL"); sys.exit(0)
if honk is not None and honk_vars.get("icon_state") == '"hrm"' and "icon_state" not in root_vars and root_vars.get("xl_global") == '"ok"':
    print("XPASS")
elif img is None and root_vars.get("icon_state") == '"hrm"' and "xl_global" not in root_vars:
    print("XFAIL")
else:
    print("FAIL")
PY
                )
            fi ;;
        w6a_full_paths_indent)
            if [[ ( $status == 255 || $status == 1 ) && ! -s $1.dmb ]]; then
                local want_path="$PWD/w6a_full_paths_sub/bad_indent.dm"
                if [[ $platform == windows ]]; then
                    if (( ${#launcher[@]} == 0 )) && command -v cygpath >/dev/null 2>&1; then
                        want_path=$(cygpath -w -l "$want_path" 2>/dev/null || cygpath -w "$want_path")
                    elif (( ${#launcher[@]} > 0 )) && command -v winepath >/dev/null 2>&1; then
                        want_path=$(winepath -w "$want_path")
                    fi
                fi
                result=$("${PYTHON:-python3}" - log "$want_path" "$platform" "$1" "$version" <<'PY'
import os, re, sys
lines = open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()
want_raw, plat, fixture, want_ver = sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
if any(l.startswith(("BUG:", "runtime error:")) for l in lines):
    print("FAIL"); sys.exit(0)
summaries = [l for l in lines if re.search(r"(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)", l)]
if len(summaries) != 1 or not re.fullmatch(rf"{re.escape(fixture)}\.dmb - 2 errors, 0 warnings \([^()]*[0-9]:[0-9][^()]*\)", summaries[0]):
    print("FAIL"); sys.exit(0)
diags = [l for l in lines if re.match(r"^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:|: cannot find file$|unable to open ", l)]
if len(diags) != 2:
    print("FAIL"); sys.exit(0)
banner_re = re.compile(r"^DM compiler version ([0-9]+(?:\.[0-9]+)+)$")
load_re = re.compile(rf"^loading (?:(?:[A-Za-z]:)?[^:\n]*[/\\])?(?:{re.escape(fixture)}\.dme|bad_indent\.dm)$")
time_re = re.compile(r"^Total time: [0-9]+:[0-9]{2}(?::[0-9]{2})?$")
summary_re = re.compile(rf"^{re.escape(fixture)}\.dmb - 2 errors, 0 warnings \([^()]*[0-9]:[0-9][^()]*\)$")
diag_set = set(diags)
banners = 0
times = 0
for l in lines:
    if l in diag_set or not l.strip():
        continue
    m = banner_re.fullmatch(l)
    if m:
        banners += 1
        if banners > 1 or (want_ver and m.group(1) != want_ver):
            print("FAIL"); sys.exit(0)
    elif load_re.fullmatch(l):
        continue
    elif time_re.fullmatch(l):
        times += 1
        if times > 1:
            print("FAIL"); sys.exit(0)
    elif summary_re.fullmatch(l):
        continue
    else:
        print("FAIL"); sys.exit(0)
def norm_path(p):
    p = p.replace("\\", "/")
    p = re.sub(r"/+", "/", p)
    if re.match(r"^[a-zA-Z]:/", p):
        drive, rest = p[:2], p[2:]
        p = drive + os.path.normpath(rest).replace("\\", "/")
    else:
        p = os.path.normpath(p).replace("\\", "/")
    if plat == "windows":
        p = p.lower()
    return p
want_real = os.path.realpath(want_raw) if os.path.exists(want_raw) else want_raw
want_candidates = {norm_path(want_raw), norm_path(want_real)}
want_has_drive = any(bool(re.match(r"^[a-zA-Z]:/", w)) for w in want_candidates)
seen = []
for d in diags:
    m = re.fullmatch(r"^(.+):([34]):error: inconsistent indentation$", d)
    if not m:
        print("FAIL"); sys.exit(0)
    found_raw, lineno = m.group(1), m.group(2)
    is_abs = found_raw.startswith("/") or bool(re.match(r"^[a-zA-Z]:[\\/]", found_raw))
    if not is_abs:
        print("FAIL"); sys.exit(0)
    found_norm = norm_path(found_raw)
    if found_norm.rsplit("/", 1)[-1] != "bad_indent.dm":
        print("FAIL"); sys.exit(0)
    found_real = os.path.realpath(found_raw) if os.path.exists(found_raw) else found_raw
    found_candidates = {found_norm, norm_path(found_real)}
    matched = False
    if os.path.exists(found_raw) and os.path.exists(want_raw):
        try:
            matched = os.path.samefile(found_raw, want_raw)
        except OSError:
            matched = False
    if not matched:
        if want_has_drive:
            matched = bool(found_candidates & want_candidates)
        elif plat == "windows":
            found_stripped = {f[2:] if re.match(r"^[a-zA-Z]:/", f) else f for f in found_candidates}
            matched = bool(found_stripped & want_candidates)
        else:
            matched = bool(found_candidates & want_candidates)
    if not matched:
        print("FAIL"); sys.exit(0)
    seen.append(lineno)
print("PASS" if sorted(seen) == ["3", "4"] else "FAIL")
PY
                )
            fi ;;
        w6a_empty_file_literal|w6a_const_log_error_order|w6a_bad_embedded_expr_msg|w6a_reserved_in_var|w6a_dm_interface_in_proc|w6a_for_space_var|w6a_embedded_line_comment_trail|w6a_atom_proc_cross|w6a_atom_proc_uncross|w6b_missing_skin|w6b_dangling_if|w6b_get_dist_proc|w6b_var_parens|w6b_nonexistent_type_var|w6c_bare_return_parent|w6c_interp_parent|w6c_abs_proc_in_proc)
            if [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then result=PASS; fi ;;
        w6a_goto_typepath)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: (/datum: (invalid (goto target|label)|undefined label|bad label|expected label)|goto: (invalid (target|label)|expected label)|invalid goto( target)?)$"; then result=XPASS; fi ;;
        w6a_lentext_zero_args)
            if [[ $status == 0 && -s $1.dmb ]] &&
               match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:2:warning (new_name): lentext: lentext is being phased out; replace with length"; then
                result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && {
                match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: lentext: (expected 1 argument( \\(found 0\\))?|too few arguments|wrong number of arguments)$" ||
                match_diagnostics_re "$1" '1 error, 1 warning' \
                    "^$1\\.dme:2:error: lentext: (expected 1 argument( \\(found 0\\))?|too few arguments|wrong number of arguments)$" \
                    "^$1\\.dme:2:warning \\(new_name\\): lentext: lentext is being phased out; replace with length$"
            }; then
                result=XPASS
            fi ;;
        w6a_lentext_two_args)
            if [[ $status == 0 && -s $1.dmb ]] &&
               match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:2:warning (new_name): lentext: lentext is being phased out; replace with length"; then
                result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && {
                match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: lentext: (expected 1 argument( \\(found 2\\))?|too many arguments|wrong number of arguments)$" ||
                match_diagnostics_re "$1" '1 error, 1 warning' \
                    "^$1\\.dme:2:error: lentext: (expected 1 argument( \\(found 2\\))?|too many arguments|wrong number of arguments)$" \
                    "^$1\\.dme:2:warning \\(new_name\\): lentext: lentext is being phased out; replace with length$"
            }; then
                result=XPASS
            fi ;;
        w6a_lentext_one_arg_control|w6b_empty_if_warn)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:$expected"; then result=PASS; fi ;;
        w6a_var_repeated_const_path)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '2 errors, 0 warnings' \
                   "^$1\\.dme:1:error: ((var|const|var/const|foo/bar/var/const/x|x): (bad variable definition|duplicate (var|const) modifier|duplicate modifier|invalid variable( path| definition)?|invalid var modifier)|bad variable definition|duplicate (var|const) modifier)$" \
                   "^$1\\.dme:2:error: ((var|const|var/const|\\./var/const/y|y): (bad variable definition|duplicate (var|const) modifier|duplicate modifier|invalid variable( path| definition)?|invalid var modifier)|bad variable definition|duplicate (var|const) modifier)$"; then result=XPASS; fi ;;
        w6a_embedded_line_comment)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:[23]:error: (bad embedded expression \\[//\\]|unterminated embedded expression.*|end of file: expected \\]|//: (comment not allowed in embedded expression|invalid embedded expression))$"; then result=XPASS; fi ;;
        w6a_embedded_line_comment_assign)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:2:error: location of top-most unmatched {"; then
                result=PASS
            fi ;;
        w6a_empty_interp)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: (bad embedded expression \\[\\]|empty embedded expression( \\[\\])?|\\[\\]: (empty|bad|missing) embedded expression)$"; then result=XPASS; fi ;;
        w6a_param_leading_slash_var)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:1:error: ((/var/x|/var|var/x): (bad argument definition|invalid argument( definition)?|invalid parameter( definition)?|invalid variable( definition)?)|bad argument definition)$"; then result=XPASS; fi ;;
        w6b_var_parens_bare)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:1:error: ((test|var/test): (bad argument definition|bad variable definition|invalid variable( name| definition)?|missing =)|bad argument definition)$"; then result=XPASS; fi ;;
        w6b_dup_param_default)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:1:error: (a: (duplicate (definition|argument|parameter)|redefinition|already defined)|duplicate (argument|parameter)( name)?: a)$"; then result=XPASS; fi ;;
        w6b_repeated_var_const)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: ((var|const|var/const|var/const/var/foo|foo): (bad variable definition|duplicate (var|const) modifier|duplicate modifier|invalid variable( path| definition)?|invalid var modifier)|bad variable definition|duplicate (var|const) modifier)$"; then result=XPASS; fi ;;
        w6b_nonexistent_type_decl)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: ((x|/datum/d/var/x): (undefined|unknown) (variable )?type(: /?nonexistent_type_xyz)?|(/?nonexistent_type_xyz): (undefined|unknown) type( path)?)$"; then result=XPASS; fi ;;
        w6c_nameless_verb_alone)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:1:error: ((/client/verb|verb): (invalid verb( definition| name)?|missing verb name|nameless verb|bad verb( definition)?)|invalid verb( definition| name)?|missing verb name|nameless verb)$"; then result=XPASS; fi ;;
        w6c_nameless_verb_after_named)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:3:error: ((/client/verb|verb): (invalid verb( definition| name)?|missing verb name|nameless verb|bad verb( definition)?)|invalid verb( definition| name)?|missing verb name|nameless verb)$"; then result=XPASS; fi ;;
        w6a_set_indented_mid_proc)
            if [[ $status == 0 && -s $1.dmb ]]; then
                if match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
                elif ! grep -aFq 'warning (unused_var):' log && {
                    match_diagnostics_re "$1" '0 errors, 1 warning' "^$1\\.dme:(4|9|14):warning( \\((set|misplaced_set|proc_set|syntax|deprecated)\\))?: ((set|name): )?(misplaced set( statement)?|set( statement)? (must be|should be|not allowed|ignored|at (the )?(start|top|beginning)).*)$" ||
                    match_diagnostics_re "$1" '0 errors, 3 warnings' \
                        "^$1\\.dme:4:warning( \\((set|misplaced_set|proc_set|syntax|deprecated)\\))?: ((set|name): )?(misplaced set( statement)?|set( statement)? (must be|should be|not allowed|ignored|at (the )?(start|top|beginning)).*)$" \
                        "^$1\\.dme:9:warning( \\((set|misplaced_set|proc_set|syntax|deprecated)\\))?: ((set|name): )?(misplaced set( statement)?|set( statement)? (must be|should be|not allowed|ignored|at (the )?(start|top|beginning)).*)$" \
                        "^$1\\.dme:14:warning( \\((set|misplaced_set|proc_set|syntax|deprecated)\\))?: ((set|name): )?(misplaced set( statement)?|set( statement)? (must be|should be|not allowed|ignored|at (the )?(start|top|beginning)).*)$"
                }; then result=XPASS; fi
            fi ;;
        w6a_set_late_unindented)
            if [[ $status == 0 && -s $1.dmb ]]; then
                if match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
                elif ! grep -aFq 'warning (unused_var):' log &&
                   match_diagnostics_re "$1" '0 errors, 1 warning' "^$1\\.dme:3:warning( \\((set|misplaced_set|proc_set|syntax|deprecated)\\))?: ((set|name): )?(misplaced set( statement)?|set( statement)? (must be|should be|not allowed|ignored|at (the )?(start|top|beginning)).*)$"; then result=XPASS; fi
            fi ;;
        w6a_macro_direct_directive|w6a_macro_wrap_directive)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:${expected}[[:space:]]*$"; then
                result=PASS
            fi ;;
        w6a_macro_param_directive)
            if [[ $status == 255 && ! -s $1.dmb ]]; then
                if match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                    result=XFAIL
                elif match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: #error[[:space:]]+help[[:space:]]*$"; then
                    result=XPASS
                fi
            fi ;;
        w6a_abs_label_proc_style)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:$expected"; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && {
                match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:4:error: (proc definition not allowed inside another proc|(/proc/check_abs_label/sub|sub): (invalid (label|proc)( definition)?|bad label|proc definition not allowed inside another proc)|bad label( definition)?)$" ||
                match_diagnostics_re "$1" '1 error, 1 warning' \
                    "^$1\\.dme:4:error: (proc definition not allowed inside another proc|(/proc/check_abs_label/sub|sub): (invalid (label|proc)( definition)?|bad label|proc definition not allowed inside another proc)|bad label( definition)?)$" \
                    "^$1\\.dme:2:warning \\(unused_var\\): v: variable defined but not used$"
            }; then result=XPASS; fi ;;
        w6a_div_literal_null_interp)
            if ((number < first)); then
                if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
                elif [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then result=XPASS; fi
            else
                if [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then result=PASS; fi
            fi ;;
        w6c_colon_world)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:5:error: :w6c_player: undefined type path"; then
                result=XFAIL
            fi ;;
        w6c_seq_catch_same)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:4:error: ex: previous definition"; then
                result=XFAIL
            fi ;;
        w6c_nameless_verb)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:1:error: ((/client/verb|verb): (invalid verb( definition| name)?|missing verb name|nameless verb|bad verb( definition)?)|invalid verb( definition| name)?|missing verb name|nameless verb)$"; then result=XPASS
            elif [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 1 warning' "$1.dme:$expected"; then
                result=XFAIL
            fi ;;
        w6c_dmm_undef_key)
            if [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics_mapfail_file log "$1" '1 error, 0 warnings' "$expected"; then
                result=PASS
            fi ;;
        w6c_nested_raw_bracket)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics_ordered "$1" '3 errors, 0 warnings' \
                   "$1.dme:2:error: unterminated text (expecting \")" \
                   "$1.dme:2:error: ]: expected }" \
                   "$1.dme:2:error: location of top-most unmatched {"; then
                result=XFAIL
            fi ;;
        w6c_overload_or_standalone)
            if [[ $status == 0 && -s $1.dmb ]]; then
                if match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
                elif match_diagnostics "$1" '0 errors, 2 warnings' \
                    "$1.dme:8:warning (no_effect): |: statement has no effect" \
                    "$1.dme:9:warning (no_effect): |: statement has no effect"; then
                    result=XFAIL
                fi
            fi ;;
        w6c_kw_global_newproc_typed|w6c_kw_static_newproc_typed)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '3 errors, 0 warnings' \
                   "$1.dme:7:error: a.mine: undefined proc" \
                   "$1.dme:7:error: b.mine: undefined proc" \
                   "$1.dme:7:error: a.mine: undefined proc"; then
                result=XFAIL
            fi ;;
        executor)
            if [[ $status == 0 && -s executor.dmb ]] && IFS= read -r header < executor.dmb && [[ $header == "$expected" ]]; then result=PASS; fi ;;
        executor_args)
            if [[ $status == 0 && -s executor_args.dmb ]] && IFS= read -r header < executor_args.dmb; then
                if [[ $header == "$expected" ]]; then result=XPASS
                elif [[ $header == '#!/usr/local/byond/bin/DreamDaemon -CGI-logself' ]]; then result=XFAIL; fi
            fi ;;
        warning|warning_quote)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fxq "$1.dme:$expected" log && grep -Fq '0 errors, 1 warning' log; then result=PASS; fi ;;
        pragma)
            if [[ $status == 0 || $status == 255 ]] && grep -Fq "pragma.dme:$expected" log && grep -Fq '1 error, 0 warnings' log; then result=PASS; fi ;;
        final)
            if [[ $status == 255 && ! -s final.dmb ]] && grep -Fxq "final.dme:$expected" log && grep -Fxq 'final.dme:2:error: n: final definition' log && grep -Fq '2 errors,' log; then result=PASS; fi ;;
        parent)
            if [[ $status == 0 && -s parent.dmb ]]; then
                if ! grep -q 'warning (' log; then
                    result=PASS
                    if [[ $number == 1638 ]]; then result=XPASS; fi
                elif [[ $number == 1638 ]] && grep -q 'warning (empty_parent)' log; then
                    result=XFAIL
                fi
            fi ;;
        cli)
            if [[ $platform == windows ]]; then expected='dm.exe [options]'; fi
            if [[ $status == 1 ]] && grep -Fq "$expected" log; then result=PASS; fi ;;
        style|page|css_unit)
            if [[ ( $status == 255 || $status == 1 ) && ! -s $1.dmb ]] && grep -aFq "$expected" log; then result=PASS; fi ;;
        w6b_empty_if)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 0 && -s $1.dmb ]] && match_diagnostics_re "$1" '0 errors, 1 warning' "^$1\\.dme:2:warning \\(no_effect\\): if: if statement has no effect$"; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: (if: (empty if( statement)?|empty statement|missing body)|empty if( statement)?)$"; then result=XPASS; fi ;;
        w6b_empty_while)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 0 && -s $1.dmb ]] && match_diagnostics_re "$1" '0 errors, 1 warning' "^$1\\.dme:2:warning \\(no_effect\\): while: while statement has no effect$"; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:2:error: (while: (empty while( statement)?|empty statement|missing body)|empty while( statement)?)$"; then result=XPASS; fi ;;
        w6b_empty_else)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XFAIL
            elif [[ $status == 0 && -s $1.dmb ]] && match_diagnostics_re "$1" '0 errors, 1 warning' "^$1\\.dme:4:warning \\((empty_else|no_effect)\\): else: (empty else( clause| statement)?|else (clause|statement) has no effect)$"; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics_re "$1" '1 error, 0 warnings' "^$1\\.dme:4:error: (else: (empty else( clause| statement)?|empty statement|missing body)|empty else( clause| statement)?)$"; then result=XPASS; fi ;;
        w6b_define_type_space)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '3 errors, 1 warning' \
                   "$1.dme:$expected" \
                   "$1.dme:3:error: d: undefined var" \
                   "$1.dme:4:error: d.len: undefined var" \
                   "$1.dme:3:warning (unused_var): /: variable defined but not used"; then
                result=XFAIL
            fi ;;
        w6b_builtin_named_arg|w6b_builtin_named_copytext_first|w6b_builtin_named_copytext_start|w6b_builtin_named_copytext_end)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:2:error: arglist: arglist() or named arguments cannot be used here"; then
                result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                result=XFAIL
            fi ;;
        w6b_builtin_named_roll_first|w6b_builtin_named_roll_later)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:2:error: : missing expression"; then
                result=XFAIL
            fi ;;
        w6b_absent_colon)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '1 error, 1 warning' \
                   "$1.dme:$expected" \
                   "$1.dme:2:warning (unused_var): u: variable defined but not used"; then
                result=PASS
            fi ;;
        w6b_var_parens_list)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:3:error: bad argument definition"; then
                result=PASS
            fi ;;
        w6b_error_warn_counts)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '5 errors, 5 warnings' \
                   "$1.dme:1:error: #error \"e1\"" \
                   "$1.dme:2:error: #error \"e2\"" \
                   "$1.dme:3:error: #error \"e3\"" \
                   "$1.dme:4:error: #error \"e4\"" \
                   "$1.dme:5:error: #error \"e5\"" \
                   "$1.dme:6:warning: #warn \"w1\"" \
                   "$1.dme:7:warning: #warn \"w2\"" \
                   "$1.dme:8:warning: #warn \"w3\"" \
                   "$1.dme:9:warning: #warn \"w4\"" \
                   "$1.dme:10:warning: #warn \"w5\""; then
                result=PASS
            fi ;;
        w6b_image_step_xy)
            if [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '2 errors, 1 warning' \
                   "$1.dme:$expected" \
                   "$1.dme:3:error: I.step_y: undefined var" \
                   "$1.dme:2:warning (unused_var): I: variable defined but not used"; then
                if ((number < first)); then result=XPASS; else result=PASS; fi
            elif ((number < first && status == 0)) && [[ -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then
                result=XFAIL
            fi ;;
        tail_param_valid_control|tail_if_longer_alias_control|tail_path_cross_root_explicit)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then result=PASS; fi ;;
        tail_safe_untyped_dot_same_name)
            if [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then result=PASS; fi ;;
        tail_param_undef_body_ref)
            local ref_param_re="^$1\\.dme:1:error: ((a\\.b\\.c\\.d|\\.): (bad argument definition|invalid (argument|parameter)( name| definition)?|unexpected token|missing comma ',' or right-paren '\\)')|bad argument definition|invalid (argument|parameter)( name| definition)?)$"
            local ref_body_re="^$1\\.dme:2:error: returna\\.b\\.c\\.d: undefined var$"
            if [[ $status == 255 && ! -s $1.dmb ]]; then
                if match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                    result=XFAIL
                elif match_diagnostics_re "$1" '1 error, 0 warnings' "$ref_param_re" ||
                   { match_diagnostics_re "$1" '2 errors, 0 warnings' "$ref_param_re" "$ref_param_re" && diagnostics_are_distinct log; } ||
                   match_diagnostics_re "$1" '2 errors, 0 warnings' "$ref_param_re" "$ref_body_re"; then
                    result=XPASS
                fi
            fi ;;
        path_cross_root|tail_path_cross_root_override)
            if [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                result=XFAIL
            elif [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then
                run_project_daemon "$1.dmb" 30
                local cr_rc=0
                check_naptime_log_marker '^PATH=' 'PATH=/datum/proc/cross_root_target:1' . || cr_rc=$?
                rm -f dd.log dd.out dd.out.raw naptime.log
                if (( cr_rc == 0 )); then result=XPASS
                elif (( cr_rc == 2 )); then result=ERROR; reason=$dd_err
                fi
            fi ;;
        tail_macro_escaped_ident_wrapped)
            if [[ $status == 255 && ! -s $1.dmb ]] && ! grep -aFq 'aasdf' log &&
               match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                result=PASS
            fi ;;
        tail_if_long_macro_branches)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then
                result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '4 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:6:error: #error short wrong branch" \
                   "$1.dme:10:error: unexpected token: HING" \
                   "$1.dme:13:error: #error long wrong branch"; then
                result=XFAIL
            fi ;;
        tail_var_block_proc_decl)
            local vb_msg='(bad variable definition|invalid variable( name| definition)?|missing =|unexpected token|proc definition not allowed( in var( block)?)?)'
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then
                result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && {
                match_diagnostics_re "$1" '1 error, 0 warnings' \
                    "^$1\\.dme:3:error: ((New|New\\(\\)|\\(): ${vb_msg}|bad variable definition|proc definition not allowed( in var( block)?)?)$" ||
                match_diagnostics_re "$1" '4 errors, 0 warnings' \
                    "^$1\\.dme:3:error: ((New|New\\(\\)|\\(): ${vb_msg}|bad variable definition|proc definition not allowed( in var( block)?)?)$" \
                    "^$1\\.dme:4:error: ((Del|Del\\(\\)|\\(): ${vb_msg}|bad variable definition|proc definition not allowed( in var( block)?)?)$" \
                    "^$1\\.dme:5:error: ((Billy|Billy\\(\\)|\\(): ${vb_msg}|bad variable definition|proc definition not allowed( in var( block)?)?)$" \
                    "^$1\\.dme:6:error: ((Mandy|Mandy\\(mob/M\\)|\\(): ${vb_msg}|bad variable definition|proc definition not allowed( in var( block)?)?)$"
            }; then
                result=XPASS
            fi ;;
        tail_macro_chain_bare)
            if [[ $status == 0 && -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then
                result=XPASS
            elif [[ $status == 255 && ! -s $1.dmb ]] &&
               match_diagnostics "$1" '4 errors, 0 warnings' \
                   "$1.dme:$expected" \
                   "$1.dme:8:error: _END: expected end of statement" \
                   "$1.dme:8:error: ): expected }" \
                   "$1.dme:6:error: location of top-most unmatched {"; then
                result=XFAIL
            fi ;;
        zero_div_null_lit)
            if [[ $status == 255 && ! -s $1.dmb ]] && match_diagnostics "$1" '1 error, 0 warnings' "$1.dme:$expected"; then
                if ((number < first)); then result=XPASS; else result=PASS; fi
            elif ((number < first && status == 0)) && [[ -s $1.dmb ]] && match_diagnostics "$1" '0 errors, 0 warnings'; then
                result=XFAIL
            fi ;;
        *)
            if [[ $status == 255 && ! -s $1.dmb ]] && grep -Fq "$1.dme:$expected" log && grep -Fq '1 error,' log; then
                if ((number < first)); then result=XPASS; else result=PASS; fi
            elif ((number < first && status == 0)) && [[ -s $1.dmb ]]; then
                result=XFAIL
            fi ;;
    esac
    if [[ $result == XFAIL ]]; then
        reason=$(grep -am1 -E ':[0-9]+:(error|warning)' log || true)
        if [[ -z $reason && $1 == executor_args ]]; then reason="Compiler wrote header $header"
        elif [[ -z $reason ]]; then reason="Compiler accepted $1.dme"; fi
    fi
    record "$result" "$reason"
    if [[ $result == FAIL ]]; then echo "Compiler exit $status"; cat log; fi
}
probe locked 1637 '' 2955753
probe inode 1689 '' 2991326
probe executor 1637 '#!/usr/bin/env DreamDaemon'
probe warning 1637 '1:warning: #warn naptime'
probe directive 1637 '1:error: #error naptime' 1104190
probe pragma 1637 '3:error (new_name): lentext:'
probe implied 1648 '2:error: __IMPLIED_TYPE__: __IMPLIED_TYPE__ macro cannot be used here'
probe optimize 1690 '1:error: expected on or off'
probe final 1637 '4:error: n: override not allowed'
probe parent 1639 '' 2926432
probe initial 1644 '6:error: a.result: cannot use initial() with a proc' 2946444
probe cross 1638 '2:error: a.Cross: undefined proc'
probe loc 1643 '2:error: returna.loc: undefined var'
probe key 1670 '1:error: list: numbers are not allowed as associative list keys except in alist()' 2981364
probe divide 1673 '1:error: null: attempted division by zero' 2983436
probe gradient 1637 '2:error: gradient: expected 2 or more arguments (found 1)' 2818405
probe void 1682 '5:error: missing expression' 2987326
probe cli 1682 'DreamMaker [options]' 2987788
probe css 1637 '' 2611253
probe page 1681 'page.dms:1:error: near ;: invalid color value' 2986678
probe style 1681 'style.dme:1:error: near ;: invalid color value' 2986678
probe pragma_ignore 1637 '7:warning (unused_var): warned_var:'
probe pragma_multi 1637 'pragma_multi.dme:9:error (new_name): lentext:'
probe pragma_lint 1637 ''
probe pragma_inherit 1637 'pragma_inherit.dm:2:error (unused_var): err_in_include:'
probe pragma_lib 1637 'pragma_lib.dme:4:error (unused_var): err_in_main:'
probe pragma_compat 1648 '3:warning (requires_version): alist:'
probe static_unused 1637 '5:warning (unused_var): box: variable defined but not used' 2954294
probe image_click 1638 '1:error: Click: undefined proc' 2963265
probe xref 1637 '3:error: .child:  compile failed (possible infinite cross-reference loop)' 2958638
probe static_initial 1637 '3:error: type::val:  compile failed (possible infinite cross-reference loop)'
probe path_operator 1637 '1:error' 2990024
probe builtin_type 1637 '3:error' 2980925
probe indent 1637 '6:error' 2970135
probe scope_chain 1685 '4:error: ::: bad var or proc() after :: operator' 2989394
probe loop_label 1637 '9:error: continueouter: label must be associated with a loop' 2993712
probe macro_space 1637 '5:error: unrecognized token: ::' 2976632
probe macro_astype 1648 '5:error: unrecognized token: ?.' 2988673
probe macro_astype_dot 1648 '5:error: .: expected end of statement' 2988673
probe duplicate_def 1683 '5:error: final: previous definition' 2983339
probe css_unit 1681 "css_unit.dme:1:error: near 1500ms: invalid number: '1500ms'" 2986950
probe div_space 1690 "2:error: 10: missing comma ',' or right-paren ')'" 2993172
probe div_var 1690 '5:error: div_h.wait/div_g: undefined var' 2993172
probe for_dot_newline 1637 '5:error' 2935930
probe indent_control 1637 '6:error' 2970135
probe macro_chain 1637 "6:error: _END: missing comma ',' or right-paren ')'" 2976632
probe path_cross_root 1637 '4:error: return/mob/living.proc/cross_root_target: undefined type path' 2965208
probe self_scope 1637 '3:error: type::stuff:  compile failed (possible infinite cross-reference loop)' 2895330
probe call_string 1637 '' '2381958 2342785'
probe parent_value 1637 '2:error: ..: .. is not a var' 2131278
probe parent_cycle 1637 '2:error: /atom: invalid parent type' '92016 2294488 2382095 2473422'
probe use_before_decl 1637 '2:warning (var_before_def): x: use of x precedes its definition' 2016783
probe empty_for_comma 1637 '2:error: for: malformed for statement' 2374768
probe io_no_parent 1637 '' 2911625
probe switch_after_else 1637 '8:error: +=: expected "if" or "else"' 2876217
probe dup_local_new 1637 '3:error: a: duplicate definition' 2856516
probe dup_loop_new 1637 '3:error: b: duplicate definition' 2856516
probe include_missing_nl 1637 '1:error: unable to open "nonexistent_local_target.dm".' 2887169
probe include_missing_eof 1637 '1:error: unable to open "nonexistent_local_target.dm".' 2887169
probe static_implicit_var 1637 '4:error: field: invalid variable' 2798254
probe static_implicit_proc 1637 '7:error: shared_helper: implicit source' 2798254
probe static_explicit_src 1637 '3:error: src: undefined var' 2798254
probe static_explicit_usr 1637 '3:error: usr: undefined var' 2798254
probe dup_local_global_atom 1637 '6:error: x: duplicate definition' 2846816
probe image_subtype_click 1638 '2:error: Click: undefined proc' 2963265
probe atom_click_control 1637 '' 2963265
probe image_particles_read 1637 '3:error: returnim.particles: undefined var' 2698638
probe image_particles_write 1637 '3:error: im.particles: undefined var' 2698638
probe static_local_read 1637 '4:warning (unused_var): b: variable defined but not used' 2830902
probe static_local_write 1637 '4:warning (unused_var): b: variable defined but not used' 2830902
probe proc_in_var_tab 1637 '4:error: return1: missing =' 2884851
probe proc_in_var_space 1637 '3:error: inconsistent indentation' 2884851
probe var_block_new 1637 '2:error: ..: missing =' 1992328
probe global_as_value 1637 '2:error' 85024
probe call_number 1637 '2:warning (no_effect): : statement has no effect' 2342785
probe call_number_paren 1637 '2:error' 2342785
probe dup_param 1637 '1:error' 2737322
probe dup_local_param 1637 '2:error: a: duplicate definition' 2637941
probe switch_var_lo 1637 '4:error: lo: expected a constant number' 2750423
probe switch_var_hi 1637 '4:error: hi: expected a constant number' 2750423
probe switch_text_lo 1637 '3:error: "1": expected a constant number' 2750423
probe switch_text_hi 1637 '3:error: "5": expected a constant number' 2750423
probe safe_pre_inc_warn 1637 '' 2669054
probe safe_post_dec_warn 1637 '' 2669054
probe image_vis_flags 1637 '2:error: vis_flags: undefined var' 2637393
probe image_vis_locs 1637 '2:error: vis_locs: undefined var' 2637393
probe atom_vis_flags 1637 '2:error: vis_flags: undefined var' 2637393
probe macro_escaped_ident 1637 '3:error: asdf: undefined var' 2561405
probe orphan_possessive 1637 '2:error: "\His": macro \His requires preceding expression' 2540746
probe if_long_macro 1637 '3:error: unexpected token: G' 2404042
probe param_dotted 1637 '1:error' 83489
probe param_call 1637 '1:error' 83489
probe param_double_call 1637 '1:error' 83489
probe param_world_member 1637 '1:error' 83489
probe parent_root_new 1637 '3:error: /: invalid parent type' 2284338
probe max_errors 1637 '' 2614870
probe executor_args 1637 '#!/usr/local/byond/bin/DreamDaemon -CGI -logself' 2546307
probe abs_path 1637 '' 2402692
probe warning_quote 1637 "1:warning: #warn This can't possibly work!" 754835
probe directive_quote 1637 "1:error: #error This can't possibly work!" 754835
probe direct_call_wrong_type 1637 '5:error: o.mob_only_fn: undefined proc' 2421598
probe safe_call_wrong_type 1637 '5:error: o.mob_only_fn: undefined proc' 2421598
probe proc_invalid_modifier 1637 '1:error' 2067218
probe proc_invalid_modifier_static 1637 '1:error' 2067218
probe proc_invalid_modifier_const 1637 '1:error' 2067218
probe static_var_used_local 1637 '4:warning (unused_var): d: variable defined but not used' 2152283
probe banner_green_scope 1637 '10:error: /obj/bn_item/banner/green::color:  compile failed (possible infinite cross-reference loop)' 2942885
probe banner_green_scope_control 1637 '' 2942885
probe newlist_subtype_before 1637 '' 2220240
probe newlist_subtype_after 1637 '4:error: /obj/nl_sub_after: bad constant' 2220240
probe colon_cross_branch_var 1637 '6:error: returnother_typed:mob_only_val: undefined var' 72154
probe vars_same_name_as_next_type 1637 '8:error: MapType111: undefined var' 111292
probe self_modified_type 1637 '3:error: /obj/self_mod_win:  compile failed (possible infinite cross-reference loop)' 2388972
probe w6a_empty_file_literal 1637 "1:error: '': invalid file" 2109791
probe w6a_const_log_error_order 1637 '2:error: 1: log(1,2) is not computable' 2152252
probe w6a_waitfor_child_true 1637 '6:warning (redundant_waitfor): =: waitfor = TRUE is now obsolete, since it is the default behavior' 2176100
probe w6a_macro_curly_braces_arg 1637 '3:error: unterminated text doc (expecting "})' 2303152
probe w6a_macro_closing_brace_indent 1637 "8:error: inconsistent indentation or missing '}'" 2356099
probe w6a_initial_const_var 1637 '' 2091430
probe w6a_initial_builtin_const 1637 '' 2274403
probe w6a_anon_type_const_var 1637 '3:error: W6A_DENS: undefined var' 2129943
probe w6a_var_repeated_const_path 1637 '1:error' 2130844
probe w6a_goto_typepath 1637 '2:error' 2383110
probe w6a_lentext_zero_args 1637 '2:error' 2665358
probe w6a_lentext_two_args 1637 '2:error' 2665358
probe w6a_lentext_one_arg_control 1637 '2:warning (new_name): lentext: lentext is being phased out; replace with length' 2665358
probe w6a_reserved_in_var 1637 '2:error: missing left-hand argument to in.' 2467471
probe w6a_bad_embedded_expr_msg 1637 '3:error: bad embedded expression [if(foo) foo]' 2067206
probe w6a_embedded_line_comment 1637 '2:error' 2096520
probe w6a_embedded_line_comment_assign 1637 '4:error: end of file: expected }' 2096520
probe w6a_embedded_line_comment_trail 1637 '2:error: bad embedded expression [//] bar]' 2096520
probe w6a_empty_interp 1637 '2:error' 2109783
probe w6a_dm_interface_in_proc 1637 '3:error: return_dm_interface: undefined var' 2285984
probe w6a_dm_interface_control 1637 '' 2285984
probe w6a_set_indented_mid_proc 1637 'warning' 2299167
probe w6a_set_late_unindented 1637 'warning' 2299167
probe w6a_set_leading_control 1637 '' 2299167
probe w6a_for_space_var 1637 "3:error: i: missing comma ',' or right-paren ')'" 2310224
probe w6a_for_space_var_control 1637 '' 2310224
probe w6a_macro_direct_directive 1637 '2:error: #error[[:space:]]+help' 2366472
probe w6a_macro_param_directive 1637 '2:error: expected expression' 2366472
probe w6a_macro_wrap_directive 1637 '3:error: #error[[:space:]]+help' 2366472
probe w6a_empty_var_then_ternary 1637 '6:error: ?: bad variable definition' 2376366
probe w6a_abs_label_proc_style 1637 '2:warning (unused_var): v: variable defined but not used' 2383112
probe w6a_abs_label_normal_control 1637 '' 2383112
probe w6a_param_leading_slash_var 1637 '1:error' 2830750
probe w6a_nested_define_indent 1637 '2:error: : empty type name (indentation error?)' 2845642
probe w6a_nested_define_control 1637 '' 2845642
probe w6a_local_var_message_call 1637 '' 2306737
probe w6a_local_var_output_join 1637 '' 2347010
probe w6a_local_var_output_join_interp 1637 '' 2347010
probe w6a_debug_identifier_if 1637 '' 2073467
probe w6a_paren_ternary_no_warn 1637 '' 2374624
probe w6a_global_proc_override_order 1637 '' 2925918
probe w6a_div_literal_null_interp 1673 '2:error: null: attempted division by zero' 2317890
probe w6a_mixed_eol_new 1637 '' 2113469
probe w6a_atom_cross_override 1637 '' 2047590
probe w6a_atom_proc_cross 1637 '1:error: Cross: duplicate definition (conflicts with built-in proc)' 2047590
probe w6a_atom_proc_uncross 1637 '1:error: Uncross: duplicate definition (conflicts with built-in proc)' 2047590
probe w6a_modified_mob_login 1637 '3:error: /mob:  compile failed (possible infinite cross-reference loop)' 2195233
probe w6a_modified_mob_world_new 1637 '' 2195233
probe w6a_subproject_include_dmf 1637 '' 2890122
probe w6a_linux_rel_include_underscore 1637 '' 2553663
probe w6a_full_paths_indent 1637 'inconsistent indentation' 2357843
probe w6a_xml_list_override 1637 '' 2053256
probe w6a_xml_const_expr 1637 '' 2094949
probe w6a_xml_image_sub_global 1637 '' 2134818
probe w6b_missing_skin 1637 '1:error: unable to open "missing_skin.dmf".' 85523
probe w6b_empty_if 1637 '2:warning (no_effect):' 86951
probe w6b_empty_else 1637 '4:warning (empty_else):' 86951
probe w6b_empty_while 1637 '2:warning (no_effect):' 86951
probe w6b_dangling_if 1637 '3:error: : invalid expression' 86951
probe w6b_empty_if_warn 1637 '2:warning (no_effect): if: if statement has no effect' 86951
probe w6b_builtin_named_arg 1637 '2:error: findtext: expected 2 to 4 arguments (found 1)' 104357
probe w6b_builtin_named_copytext_first 1637 '2:error: copytext: expected 2 to 3 arguments (found 1)' 104357
probe w6b_builtin_named_copytext_start 1637 '2:error: copytext: expected 2 to 3 arguments (found 1)' 104357
probe w6b_builtin_named_copytext_end 1637 '2:error: copytext: expected 2 to 3 arguments (found 1)' 104357
probe w6b_builtin_named_roll_first 1637 '2:error: arglist: arglist() or named arguments cannot be used here' 104357
probe w6b_builtin_named_roll_later 1637 '2:error: arglist: arglist() or named arguments cannot be used here' 104357
probe w6b_builtin_named_control 1637 '' 104357
probe w6b_define_type_space 1637 '3:error: list: undefined var' 106048
probe w6b_define_member_dot 1637 '3:error: .: expected end of statement' 106048
probe w6b_get_dist_proc 1637 '2:error: get_dist: invalid proc name: reserved word' 110199
probe w6b_inline_if_spawn 1637 "8:error: else: 'else' clause without preceding 'if' statement" 113281
probe w6b_var_parens 1637 '2:error: bad argument definition' 114704
probe w6b_var_parens_bare 1637 '1:error:' 114704
probe w6b_var_parens_list 1637 '2:error: bad argument definition' 114704
probe w6b_image_step_xy 1638 '3:error: I.step_x: undefined var' 793790
probe w6b_color_member_call 1637 '' 1028703
probe w6b_absent_colon 1637 '3:error: u:cw6_totally_absent_var_xyz: undefined var' 1511113
probe w6b_space_sep_order 1637 '2:error: =: expected 2 arguments (found 4)' 1622369
probe w6b_dup_param_default 1637 '1:error:' 1687150
probe w6b_error_warn_counts 1637 '1:error: #error "e1"' 1761473
probe w6b_nonexistent_type_decl 1637 '2:error:' 1844695
probe w6b_nonexistent_type_colon 1637 '5:error: o:x: undefined type: /nonexistent_type_xyz' 1844695
probe w6b_nonexistent_type_var 1637 '5:error: o.x: undefined type: /nonexistent_type_xyz' 1844695
probe w6b_repeated_var_const 1637 '2:error:' 1952511
probe w6c_colon_world 1637 '4:error: :w6c_grass: undefined type path' 84385
probe w6c_colon_world_control 1637 '' 84385
probe w6c_seq_catch_same 1637 '8:error: ex: duplicate definition' 1958696
probe w6c_seq_catch_renamed 1637 '' 1958696
probe w6c_nameless_verb 1637 '3:warning (unused_label): named_v: unused label' 1993834
probe w6c_nameless_verb_alone 1637 '1:error' 1993834
probe w6c_nameless_verb_after_named 1637 '3:error' 1993834
probe w6c_named_verb_control 1637 '' 1993834
probe w6c_bare_return_parent 1637 '3:error: return..: .. is not a var' 2266463
probe w6c_interp_parent 1637 '3:error: ..: .. is not a var' 2266463
probe w6c_valid_parent_control 1637 '' 2266463
probe w6c_dmm_undef_key 1637 'w6c_bad.dmm:5:error: undefined map symbol: "b"' 2338657
probe w6c_dmm_valid_key 1637 '' 2338657
probe w6c_abs_proc_in_proc 1637 '4:error: proc definition not allowed inside another proc' 2408847
probe w6c_member_before_local 1637 '4:warning (var_before_def): val: use of val precedes its definition' 98056
probe w6c_nested_raw_bracket 1637 '2:error: unterminated text (expecting ")' 2552825
probe w6c_overload_or_standalone 1637 '8:warning (no_effect): |: statement has no effect' 2528558
probe w6c_kw_global_sub_ovr 1637 '8:error: returnsrc: undefined type: /obj/sub' 2588075
probe w6c_kw_static_sub_ovr 1637 '8:error: returnsrc: undefined type: /obj/sub' 2588075
probe w6c_kw_global_newproc_typed 1637 '7:error: a.mine: undefined proc' 2588075
probe w6c_kw_static_newproc_typed 1637 '7:error: a.mine: undefined proc' 2588075
probe tail_param_valid_control 1637 '' 83489
probe tail_param_undef_body_ref 1637 '2:error: returna.b.c.d: undefined var' 83489
probe tail_if_long_macro_branches 1637 '3:error: unexpected token: G' 2404042
probe tail_if_longer_alias_control 1637 '' 2404042
probe tail_macro_escaped_ident_wrapped 1637 '3:error: asdf: undefined var' 2561405
probe tail_path_cross_root_override 1637 '7:error: return/mob/living.proc/cross_root_target: undefined type path' 2965208
probe tail_path_cross_root_explicit 1637 '' 2965208
probe tail_var_block_proc_decl 1637 '3:error' 1992328
probe tail_macro_chain_bare 1637 "8:error: _END: missing comma ',' or right-paren ')'" 2976632
probe tail_safe_untyped_dot_same_name 1637 '8:error: y.my_proc: undefined proc' 2665357
probe zero_div_null_lit 1673 '1:error: null: attempted division by zero' 2415946
finish_checks
