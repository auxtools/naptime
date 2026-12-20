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
match_diagnostics() {
    local fixture=$1 summary=$2
    shift 2
    local summary_count exact_summary actual_diags expected_diags
    summary_count=$(grep -aEc '(\.dmb - |[0-9]+ errors?, [0-9]+ warnings?)' log || true)
    [[ $summary_count == 1 ]] || return 1
    exact_summary=$(grep -aEc "^${fixture}\.dmb - ${summary} \([^()]*[0-9]:[0-9][^()]*\)$" log || true)
    [[ $exact_summary == 1 ]] || return 1
    actual_diags=$(grep -aE '^(.+:[0-9]+:)?(error|warning)( \([^)]*\))?:' log | LC_ALL=C sort || true)
    if (($#)); then
        expected_diags=$(printf '%s\n' "$@" | LC_ALL=C sort)
    else
        expected_diags=
    fi
    [[ $actual_diags == "$expected_diags" ]]
}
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
    else compile "$1.dme"; fi
    if (( status == 124 || status >= 128 && status != 255 )); then
        cat log
        exit 2
    fi
    local result=FAIL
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
        path_operator|indent|indent_control|for_dot_newline|builtin_type|global_as_value|call_number_paren|dup_param|param_dotted|param_call|param_double_call|param_world_member|proc_invalid_modifier|proc_invalid_modifier_static|proc_invalid_modifier_const)
            if [[ $status == 0 && -s $1.dmb ]] && grep -Fq '0 errors, 0 warnings' log; then result=XFAIL
            elif [[ $status == 255 && ! -s $1.dmb ]] && grep -Fq "$1.dme:$expected" log && grep -Eq '[12] errors?, 0 warnings' log; then result=XPASS; fi ;;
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
        *)
            if [[ $status == 255 && ! -s $1.dmb ]] && grep -Fq "$1.dme:$expected" log && grep -Fq '1 error,' log; then
                if ((number < first)); then result=XPASS; else result=PASS; fi
            elif ((number < first && status == 0)) && [[ -s $1.dmb ]]; then
                result=XFAIL
            fi ;;
    esac
    local reason=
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
finish_checks
