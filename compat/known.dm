/proc/known_failures(id)
    if(world.byond_version != DM_VERSION || world.byond_build != DM_BUILD)
        return null
    if(id == "types/scope/operators" && world.system_type == "MS Windows" && DM_BUILD == 1660)
        return list("\"le_gvar\" in global.vars expected 1 got 0")
    if(id == "vars/membership" && world.system_type == "MS Windows" && DM_BUILD == 1660)
        return list("\"meow\" in d.vars expected 1 got 0", "\"name\" in o.vars expected 1 got 0")
    if(id == "json/control_characters" && DM_BUILD < 1690)
        var/list/errors = list()
        for(var/code = 1 to 31)
            if(code in list(8, 9, 10, 12, 13))
                continue
            errors += "text2ascii(json_decode(encoded)) expected [code] got [56320 + code]"
        return errors
    if(id == "text/trim/empty" && DM_BUILD < 1647)
        return list(\
            "trimtext(\"\") expected \"\" got null",\
            "trimtext(\"   \") expected \"\" got null",\
            "trimtext(\"\\n\\t\") expected \"\" got null")
    switch(id)
        if("alist/release/key")
            if(DM_BUILD >= 1648 && DM_BUILD < 1688)
                return list("refcount(key) - n expected 0 got 1")
        if("alist/subtract/self")
            if(DM_BUILD >= 1648 && DM_BUILD < 1683)
                return list(\
                    "length(items) expected 0 got 2",\
                    "\"b\" in items expected 0 got 1",\
                    "\"c\" in items expected 0 got 1")
        if("alist/subtract/self_direct")
            if(DM_BUILD >= 1648 && DM_BUILD < 1683)
                return list(\
                    "length(items) expected 0 got 2",\
                    "\"b\" in items expected 0 got 1",\
                    "\"c\" in items expected 0 got 1",\
                    "json_encode(items) expected \"{}\" got \"{\\\"b\\\":null,\\\"c\\\":null}\"")
        if("appearance/color/alpha")
            if(DM_BUILD < 1689)
                return list(\
                    "a.alpha expected 102 got 255",\
                    "a.alpha expected 37 got 255")
        if("appearance/color/alpha_matrix_clip_write")
            if(DM_BUILD < 1689)
                return list(\
                    "a.alpha expected 0 got 255",\
                    "a.alpha expected 0 got 255",\
                    "a.alpha expected 51 got 255")
        if("appearance/color/alpha_matrix_rounding")
            if(DM_BUILD < 1689)
                return list(\
                    "a.alpha expected 128 got 255",\
                    "a.alpha expected 1 got 255",\
                    "a.alpha expected 0 got 255")
            if(DM_BUILD >= 1689)
                return list(\
                    "a.alpha expected 128 got 127",\
                    "a.alpha expected 1 got 0")
        if("appearance/color/animate_alpha")
            if(DM_BUILD < 1689)
                return list("tinted.alpha expected 0 got 255")
        if("appearance/copy/release")
            if(DM_BUILD < 1690)
                return list("refcount(look) - n expected 0 got 1")
        if("appearance/copy/release_sources")
            if(DM_BUILD < 1690)
                return list(\
                    "refcount(img_look) - img_n expected 0 got 1",\
                    "refcount(raw_look) - raw_n expected 0 got 1",\
                    "refcount(ma_look) - ma_n expected 0 got 1")
        if("appearance/filters/copy")
            if(DM_BUILD >= 1648 && DM_BUILD < 1652)
                return list(\
                    "undefined proc or verb /Copy().",\
                    "length(b.filters) expected 1 got 0")
        if("appearance/filters/default_null_icon")
            return list(\
                "isnull(fd:icon) expected 1 got 0",\
                "isnull(o.filters\[2]:icon) expected 1 got 0")
        if("appearance/filters/names")
            if(DM_BUILD >= 1648 && DM_BUILD < 1689)
                return list("length(o.filters) expected 1 got 2")
        if("appearance/filters/replace")
            if(DM_BUILD < 1689)
                return list(\
                    "length(m.filters) expected 1 got 2",\
                    "m.filters\[1]:size expected 2 got 3",\
                    "m.filters\[\"b\"]:size expected 2 got 3")
            if(DM_BUILD < 1693)
                return list("length(m.filters) expected 1 got 2")
        if("appearance/filters/replace_adjacent")
            if(DM_BUILD < 1689)
                return list(\
                    "length(o_idx.filters) expected 1 got 2",\
                    "length(o_name.filters) expected 1 got 2",\
                    "length(o_far.filters) expected 2 got 3",\
                    "o_far.filters\[1]:name expected \"X\" got \"B\"",\
                    "o_far.filters\[1]:type expected \"blur\" got \"outline\"",\
                    "o_far.filters\[1]:size expected 2 got 5",\
                    "o_far.filters\[2]:name expected \"B\" got \"X\"",\
                    "o_far.filters\[2]:type expected \"outline\" got \"blur\"",\
                    "o_far.filters\[2]:size expected 5 got 2",\
                    "length(o_after.filters) expected 1 got 2",\
                    "o_after.filters\[1]:type expected \"outline\" got \"blur\"",\
                    "o_after.filters\[1]:size expected 5 got 2")
            if(DM_BUILD < 1693)
                return list(\
                    "length(o_idx.filters) expected 1 got 2",\
                    "length(o_name.filters) expected 1 got 2",\
                    "length(o_far.filters) expected 2 got 3",\
                    "length(o_after.filters) expected 1 got 2")
            return list(\
                "length(o_idx.filters) expected 1 got 2",\
                "length(o_name.filters) expected 1 got 2")
        if("appearance/filters/replace_type")
            if(DM_BUILD >= 1648 && DM_BUILD < 1689)
                return list(\
                    "length(o.filters) expected 3 got 4",\
                    "middle_count expected 1 got 2")
        if("appearance/image/offsets")
            if(DM_BUILD < 1652)
                return list("i.pixel_w expected 128 got 0")
        if("appearance/image/offsets_named")
            if(DM_BUILD < 1652)
                return list(\
                    "both.pixel_w expected 128 got 0",\
                    "w_only.pixel_z expected 0 got 128",\
                    "w_only.pixel_w expected 128 got 0")
        if("appearance/image/vars_pixloc")
            if(DM_BUILD == 1660 && world.system_type == "MS Windows")
                return list("\"icon_state\" in img.vars expected 1 got 0")
            if(DM_BUILD >= 1665 && DM_BUILD <= 1668)
                return list("\"pixloc\" in img.vars expected 0 got 1")
        if("appearance/invisibility")
            if(DM_BUILD < 1642)
                return list("a.invisibility expected 31 got 0")
        if("appearance/mutable/invisibility_copy")
            if(DM_BUILD < 1642)
                return list(\
                    "z_atom.invisibility expected 0 got 1",\
                    "z_atom.vars\[\"invisibility\"] expected 0 got 1",\
                    "z_raw.invisibility expected 0 got 1",\
                    "z_raw.vars\[\"invisibility\"] expected 0 got 1",\
                    "nz_atom.invisibility expected 31 got 0",\
                    "nz_atom.vars\[\"invisibility\"] expected 31 got 0",\
                    "nz_raw.invisibility expected 31 got 0",\
                    "nz_raw.vars\[\"invisibility\"] expected 31 got 0",\
                    "nz_atom.invisibility expected 0 got 1",\
                    "z_atom.vars\[\"visibility\"] expected 1 got 0",\
                    "z_raw.vars\[\"visibility\"] expected 1 got 0")
            if(DM_BUILD >= 1642 && !(DM_BUILD == 1660 && world.system_type == "MS Windows"))
                return list(\
                    "z_atom.vars\[\"visibility\"] expected 1 got 0",\
                    "z_raw.vars\[\"visibility\"] expected 1 got 0")
        if("appearance/mutable/overlay_remove")
            return list("o.overlays.len expected 0 got 1")
        if("appearance/overlay/replace_index")
            return list(\
                "cannot write to indexed value in this type of list",\
                "direct_s2 expected \"D\" got \"B\"")
        if("assignment/builtin/desc_tag_custom")
            if(DM_BUILD == 1692)
                return list(\
                    "p.desc expected \"RD_H\" got \"\"",\
                    "b.desc expected \"B_D\" got \"RD_H\"",\
                    "p.desc expected \"RD_A\" got \"init\"",\
                    "b.desc expected \"B_D\" got \"RD_A\"",\
                    "dp.tag expected \"fld_t_r2\" got null",\
                    "db.tag expected \"fld_t_b2\" got \"fld_t_r2\"",\
                    "dp.tag expected \"fld_t_r3\" got \"fld_ti_and\"",\
                    "db.tag expected \"fld_t_b3\" got \"fld_t_r3\"",\
                    "dp.tag expected \"fld_t_r4\" got null",\
                    "db.tag expected \"fld_t_b4\" got \"fld_t_r4\"",\
                    "dp.tag expected \"fld_t_r5\" got \"fld_ti_val\"",\
                    "db.tag expected \"fld_t_b5\" got \"fld_t_r5\"",\
                    "ll.len expected 3 got 0",\
                    "db.len expected 99 got 3",\
                    "ll.len expected 4 got 2",\
                    "db.len expected 99 got 4")
        if("assignment/builtin/followups")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1691)
                return list(\
                    "p.name expected \"R_F8\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_F8\"")
            if(DM_BUILD == 1692)
                return list(\
                    "p.name expected \"R_F2\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_F2\"",\
                    "p.name expected \"R_F3\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_F3\"",\
                    "p.name expected \"R_F4\" got \"init\"",\
                    "b.name expected \"B_N\" got \"R_F4\"",\
                    "p.name expected \"R_F5\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_F5\"",\
                    "p.name expected \"R_F6\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_F6\"",\
                    "dp.tag expected \"fld_f_r1\" got null",\
                    "db.tag expected \"fld_f_b1\" got \"fld_f_r1\"",\
                    "dp.tag expected \"fld_f_r3\" got \"fld_tf_init\"",\
                    "db.tag expected \"fld_f_b3\" got \"fld_f_r3\"")
        if("assignment/builtin/name_and")
            if(DM_BUILD == 1692)
                return list(\
                    "p.name expected \"R_ANDH\" got \"p_set\"",\
                    "b.name expected \"B_N\" got \"R_ANDH\"",\
                    "p.name expected \"R_ANDVH\" got \"init\"",\
                    "b.name expected \"B_N\" got \"R_ANDVH\"",\
                    "p.name expected \"R_CA\" got \"init\"",\
                    "b.name expected \"B_N\" got \"R_CA\"",\
                    "p.name expected \"\" got \"init\"",\
                    "b.name expected \"B_N\" got \"\"")
        if("assignment/builtin/name_and_bare")
            if(DM_BUILD == 1692)
                return list("Undefined variable /datum/fld_bare/var/name", "p.name expected \"R_ANDB\" got \"p_set\"")
        if("assignment/builtin/name_or")
            if(DM_BUILD == 1692)
                return list(\
                    "p.name expected \"R_HELD\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_HELD\"",\
                    "p.name expected \"R_HDESC\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_HDESC\"",\
                    "p.name expected \"R_HAX\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_HAX\"",\
                    "p.name expected \"R_HSAME\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_HSAME\"",\
                    "p.name expected \"R_VALH\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_VALH\"",\
                    "p.name expected \"R_EXPR\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_EXPR\"",\
                    "p.name expected \"R_COND\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_COND\"",\
                    "b.name expected \"B_N\" got \"\"")
        if("assignment/builtin/name_or_bare")
            if(DM_BUILD == 1692)
                return list("Undefined variable /datum/fld_bare/var/name", "p.name expected \"R_BARE\" got \"\"")
        if("assignment/builtin/rhs_and_receivers")
            if(DM_BUILD <= 1672)
                return list(\
                    "Cannot read null.name",\
                    "null_res expected null got 1")
            if(DM_BUILD == 1692)
                return list(\
                    "p.name expected \"R_OWN\" got \"\"",\
                    "bo.name expected \"PO_N\" got \"R_OWN\"",\
                    "p.name expected \"R_OTH\" got \"\"",\
                    "bo.name expected \"BO_N\" got \"R_OTH\"",\
                    "p.name expected \"R_SAFE\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_SAFE\"",\
                    "p.name expected \"R_BL1\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_BL1\"",\
                    "p.name expected \"R_METH\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_METH\"",\
                    "p.name expected \"R_GCALL\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_GCALL\"",\
                    "p.name expected \"e:R_EMB\" got \"\"",\
                    "b.name expected \"B_N\" got \"e:R_EMB\"",\
                    "p.name expected \"R_TERN\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_TERN\"",\
                    "dp.tag expected \"fld_tr_own\" got null",\
                    "db.tag expected \"fld_tb_own\" got \"fld_tr_own\"",\
                    "dp.tag expected \"fld_tr_tern\" got null",\
                    "db.tag expected \"fld_tb_tern\" got \"fld_tr_tern\"",\
                    "fld_gitem.name expected \"R_GH\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_GH\"",\
                    "p.name expected \"R_AL1\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_AL1\"",\
                    "dp.tag expected \"fld_al_r\" got null",\
                    "db.tag expected \"fld_al_b\" got \"fld_al_r\"")
        if("assignment/builtin/world")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1691)
                return list(\
                    "world.name expected \"RW_SF\" got \"\"",\
                    "b.name expected \"B_N\" got \"RW_SF\"",\
                    "world.name expected \"RW_SH\" got \"\"",\
                    "b.name expected \"B_N\" got \"RW_SH\"")
            if(DM_BUILD == 1692)
                return list(\
                    "world.name expected \"RW_HELD\" got \"\"",\
                    "b.name expected \"B_N\" got \"RW_HELD\"",\
                    "world.name expected \"RW_VAL\" got \"\"",\
                    "b.name expected \"B_N\" got \"RW_VAL\"",\
                    "world.name expected \"RW_AND\" got \"wn_init\"",\
                    "b.name expected \"B_N\" got \"RW_AND\"",\
                    "world.name expected \"RW_ANDV\" got \"wn_init\"",\
                    "b.name expected \"B_N\" got \"RW_ANDV\"",\
                    "world.name expected \"RW_CHAIN\" got \"\"",\
                    "bo.name expected \"BO_N\" got \"RW_CHAIN\"",\
                    "world.status expected \"WS_SET\" got \"\"",\
                    "b.status expected \"B_S\" got \"WS_SET\"",\
                    "world.name expected \"WN_FOL\" got \"\"",\
                    "b.name expected \"B_N\" got \"WN_FOL\"")
        if("assignment/call_arg_survival")
            if(DM_BUILD == 1691)
                return list(\
                    "Cannot read null.y",\
                    "fld_trace expected \"tk:OUT(111);tk:OUT(105);tk:OUT(211);tk:OUT(211);tk2:OUT(211,521)\" got \"tk:OUT(105);tk:OUT(211);tk:OUT(0);tk2:OUT(211,521)\"")
        if("assignment/nested_ordinary_logical")
            if(DM_BUILD == 1691)
                return list(\
                    "fld_op_nest_same_or_or_dirty(a2, oth) expected 115 got 811",\
                    "a2.x expected 115 got 811",\
                    "fld_op_nest_same_or_or_dirty(a3, oth) expected 121 got 811",\
                    "a3.x expected 121 got 811",\
                    "a3.y expected 121 got 0",\
                    "Cannot read null.y")
        if("assignment/nested_safe_logical")
            if(DM_BUILD < 1673)
                return list(\
                    "Cannot read null.x",\
                    "Cannot read null.x",\
                    "a.x expected null got 0",\
                    "sp.b.x expected 211 got 0",\
                    "sp.b.b.x expected 901 got 211",\
                    "pa.b.x expected 333 got 0",\
                    "pb.b.x expected 333 got 0",\
                    "pa.b.b.x expected 901 got 333",\
                    "pb.b.b.x expected 901 got 333")
            if(DM_BUILD >= 1673 && DM_BUILD < 1691)
                return list(\
                    "sp.b.x expected 211 got 0",\
                    "sp.b.b.x expected 901 got 211",\
                    "pa.b.x expected 333 got 0",\
                    "pb.b.x expected 333 got 0",\
                    "pa.b.b.x expected 901 got 333",\
                    "pb.b.b.x expected 901 got 333")
        if("assignment/plain_and_assign_into")
            if(DM_BUILD <= 1690)
                return list("Cannot read null.x")
        if("assignment/safe/list_copy")
            if(DM_BUILD < 1685)
                return list(\
                    "undefined variable list/var/data",\
                    "islist(thing.data\[1]) expected 1 got 0")
        if("assignment/safe/receiver")
            if(DM_BUILD < 1691)
                return list(\
                    "a.value expected 9 got 1",\
                    "b.value expected 2 got 9",\
                    "a.value expected 3 got 1",\
                    "b.value expected 2 got 18")
        if("assignment/safe/right_call")
            if(DM_BUILD < 1690)
                return list("a.value expected 5 got 1", "b.value expected 2 got 5")
        if("assignment/safe/right_list")
            if(DM_BUILD < 1690)
                return list("ai.x expected 5 got 1", "bi.x expected 2 got 5")
        if("assignment/safe_builtin_logical/chain_null")
            if(DM_BUILD < 1673)
                return list(\
                    "Cannot read null.ao",\
                    "fld_op_safe_dbl_name_or(p_mid, b) expected null got \"PM_N\"")
        if("assignment/safe_builtin_logical/chain_target")
            if(DM_BUILD <= 1672)
                return list("fld_op_safe_dbl_name_or(p, b) expected \"RS_DBL\" got \"P_N\"", "t.name expected \"RS_DBL\" got \"\"")
            if(DM_BUILD <= 1691)
                return list("t.name expected \"RS_DBL\" got \"\"", "b.name expected \"B_N\" got \"RS_DBL\"")
        if("assignment/safe_builtin_logical/null")
            if(DM_BUILD < 1673)
                return list(\
                    "Cannot read null.name",\
                    "Cannot read null.name",\
                    "Cannot read null.name",\
                    "Cannot read null.name",\
                    "Cannot read null.ao")
        if("assignment/safe_builtin_logical/target")
            if(DM_BUILD <= 1691)
                var/list/symptoms = list()
                if(DM_BUILD >= 1673)
                    symptoms += list(\
                        "p.name expected \"RS_F\" got \"\"",\
                        "b.name expected \"B_N\" got \"RS_F\"",\
                        "p.name expected \"RS_H\" got \"\"",\
                        "b.name expected \"B_N\" got \"RS_H\"",\
                        "p.name expected \"RS_AF\" got \"INIT\"",\
                        "b.name expected \"B_N\" got \"RS_AF\"",\
                        "p.name expected \"RS_AH\" got \"init\"",\
                        "b.name expected \"B_N\" got \"RS_AH\"",\
                        "p.name expected \"RS_VH\" got \"\"",\
                        "b.name expected \"B_N\" got \"RS_VH\"")
                if(DM_BUILD <= 1690)
                    symptoms += list("t.name expected \"RS_CH\" got \"\"", "can.name expected \"CAN_N\" got \"RS_CH\"")
                return symptoms
        if("assignment/safe_custom_and_chains")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.x")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1690)
                return list(\
                    "sp.b.x expected 222 got 0",\
                    "sp.b.b.x expected 901 got 222",\
                    "sp.b.x expected 222 got 0",\
                    "sp.b.b.x expected 901 got 222",\
                    "sp.b.x expected 222 got 9",\
                    "sp.b.b.x expected 901 got 222",\
                    "Cannot read null.c")
        if("assignment/safe_custom_logical/null_and")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.x")
        if("assignment/safe_custom_logical/null_or")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.x")
        if("assignment/same_receiver_logical")
            if(DM_BUILD == 1691)
                return list(\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "a.x expected 11 got 811",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 1",\
                    "a.x expected 11 got 811",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "fld_op_same_or_val_dirty(a, oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 1",\
                    "fld_op_same_and_val_dirty(a, oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "fld_op_same_or_call_dirty(a, oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "fld_op_same_or_arg_dirty(a, oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "fld_op_same_or_embed_dirty(a, oth) expected \"e=11\" got \"e=811\"",\
                    "a.x expected \"e=11\" got \"e=811\"")
        if("assignment/src_builtin_logical")
            if(DM_BUILD == 1691)
                return list("Cannot read null.icon_state")
            if(DM_BUILD == 1692)
                return list(\
                    "p.name expected \"R_SRC1\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_SRC1\"",\
                    "p.name expected \"R_SRC2\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_SRC2\"",\
                    "p.name expected \"R_SRC3\" got \"init\"",\
                    "b.name expected \"B_N\" got \"R_SRC3\"",\
                    "p.name expected \"R_SRC4\" got \"init\"",\
                    "b.name expected \"B_N\" got \"R_SRC4\"",\
                    "p.tag expected \"fld_sr_t1\" got null",\
                    "b.tag expected \"fld_sb_t1\" got \"fld_sr_t1\"")
        if("assignment/src_custom_logical")
            if(DM_BUILD < 1691)
                return list(\
                    "a.b.x expected 111 got 0",\
                    "a.b.b.x expected 901 got 111")
            if(DM_BUILD == 1691)
                return list(\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 1",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 1",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 1",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 1",\
                    "a.fld_m_imp_or_dirty(oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "a.fld_m_exp_or_dirty(oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "a.fld_m_imp_and_dirty(oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "a.fld_m_exp_and_dirty(oth) expected 11 got 811",\
                    "a.x expected 11 got 811",\
                    "Cannot read null.y",\
                    "a.x expected 11 got 0",\
                    "Cannot execute null.fld get y().",\
                    "a.x expected 11 got 0",\
                    "fld_rhs_calls expected 2 got 0",\
                    "Cannot read null.y",\
                    "a.x expected \"v=11\" got 0")
        if("assignment/untyped_colon_logical")
            if(DM_BUILD == 1691)
                return list(\
                    "Cannot read null.y",\
                    "u.x expected 11 got 0",\
                    "fld_op_untyped_same_or_dirty(u, oth) expected 11 got 811",\
                    "u.x expected 11 got 811",\
                    "fld_op_untyped_same_and_dirty(u, oth) expected 11 got 811",\
                    "u.x expected 11 got 811")
        if("assignment/untyped_colon_logical/builtin")
            if(DM_BUILD == 1692)
                return list(\
                    "p.name expected \"R_COL2\" got \"\"",\
                    "b.name expected \"B_N\" got \"R_COL2\"")
        if("assignment/untyped_colon_logical/safe")
            if(DM_BUILD < 1673)
                return list(\
                    "Cannot read null.x",\
                    "Cannot read null.x",\
                    "Cannot read null.b",\
                    "sp.b.x expected 22 got 0",\
                    "sp.b.b.x expected 901 got 22",\
                    "sp.b.x expected 33 got 5",\
                    "fld_op_safe_colon_dbl_and(sp, v) expected null got 33")
            if(DM_BUILD >= 1673 && DM_BUILD < 1691)
                return list(\
                    "sp.b.x expected 22 got 0",\
                    "sp.b.b.x expected 901 got 22")
        if("calls/arglist/new")
            if(DM_BUILD < 1683)
                return list("list index out of bounds")
        if("calls/arglist/new_default")
            if(DM_BUILD < 1683)
                return list(\
                    "err_emp_has expected null got \"list index out of bounds\"",\
                    "err_nonew_nonempty expected null got \"illegal use of list2args() or named parameters\"",\
                    "err_nonew_empty expected null got \"list index out of bounds\"")
            if(DM_BUILD >= 1683)
                return list(\
                    "err_nonew_nonempty expected null got \"illegal use of list2args() or named parameters\"",\
                    "err_nonew_empty expected null got \"illegal use of list2args() or named parameters\"")
        if("calls/arglist/release")
            if(DM_BUILD < 1690)
                return list("refcount(items) expected 1 got 2")
        if("calls/arglist/single_empty_list")
            if(DM_BUILD < 1683)
                return list(\
                    "err_zero expected null got \"list index out of bounds\"",\
                    "istype(d_zero_fwd, /datum/nt_arg_echo) expected 1 got 0")
        if("calls/dispatch/cross_type_verb")
            return list(\
                "colon_err expected null got \"undefined proc or verb /obj/nt_ct_obj/nt ct probe().\"",\
                "colon_res expected \"obj_verb\" got null")
        if("calls/dispatch/inline_new_sleep")
            return list(\
                "r3 expected 1 got null",\
                "e3.Join(\",\") expected \"done:path,after:path\" got \"after:path\"")
        if("calls/dynamic/catch_runtime")
            if(DM_BUILD >= 1648)
                return list(\
                    "uncaught dyn_crash",\
                    "p_count expected 1 got 0",\
                    "p_is_exc expected 1 got 0",\
                    "p_name expected \"dyn_crash\" got null",\
                    "p_log.Join(\",\") expected \"enter:t1:pos:3,catch,done\" got \"enter:t1:pos:3,after_inner,after_call,done\"")
        if("calls/dynamic/catch_throw")
            if(DM_BUILD >= 1648)
                return list(\
                    "uncaught \"dyn_boom\"",\
                    "p_count expected 1 got 0",\
                    "p_caught expected \"dyn_boom\" got null",\
                    "p_log.Join(\",\") expected \"enter:t1:pos:3,catch,done\" got \"enter:t1:pos:3,after_inner,after_call,done\"")
        if("calls/dynamic/waitfor")
            return list(\
                "r1 expected \"done:var\" got null",\
                "e1.Join(\",\") expected \"inner:var,after:var\" got \"after:var,inner:var\"",\
                "r2 expected \"done:new\" got null",\
                "e2.Join(\",\") expected \"inner:new,after:new\" got \"after:new,inner:new\"")
        if("calls/missing/global_arg_release")
            return list("refcount(x) - before expected 0 got 3")
        if("calls/stack/end")
            if(DM_BUILD < 1660 || (DM_BUILD == 1660 && world.system_type == "MS Windows"))
                return list("bad proc")
        if("compiler/calls/member_invalidated_arg")
            return list(\
                "res\[\"caught\"] expected 1 got 0",\
                "res\[\"got\"] expected \"none\" got \"child_old\"",\
                "r2\[\"got\"] expected \"child_new\" got \"child_old\"")
        if("compiler/comments/line_backslash")
            return list("double_ran expected 0 got 1")
        if("compiler/constfold/ieee_results")
            if((DM_BUILD >= 1648 && DM_BUILD < 1670) || DM_BUILD == 1671)
                return list(\
                    "isinf(1.#INF * -2) expected 1 got 0",\
                    "isnan(1.#IND + 7) expected 1 got 0",\
                    "isnan(1.#INF - 1.#INF) expected 1 got 0")
        if("compiler/constfold/rgb_hsv")
            if(DM_BUILD < 1693)
                return list(\
                    "lit_pos5_null expected \"#00ffff\" got \"#00ffff00\"",\
                    "con_pos5_null expected \"#00ffff\" got \"#00ffff00\"",\
                    "lit_named_null expected \"#00ffff\" got \"#00ffff00\"",\
                    "con_named_null expected \"#00ffff\" got \"#00ffff00\"")
        if("compiler/constfold/rgb_non_numeric_alpha")
            if(DM_BUILD < 1694)
                return list(\
                    "lit_str expected \"#ff0080\" got \"#ff008000\"",\
                    "con_str expected \"#ff0080\" got \"#ff008000\"",\
                    "rt_str expected \"#ff0080\" got \"#ff008000\"",\
                    "lit_named_str expected \"#ff0080\" got \"#ff008000\"",\
                    "con_named_str expected \"#ff0080\" got \"#ff008000\"",\
                    "rt_named_str expected \"#ff0080\" got \"#ff008000\"",\
                    "lit_empty expected \"#ff0080\" got \"#ff008000\"",\
                    "con_empty expected \"#ff0080\" got \"#ff008000\"",\
                    "rt_empty expected \"#ff0080\" got \"#ff008000\"",\
                    "lit_path expected \"#ff0080\" got \"#ff008000\"",\
                    "con_path expected \"#ff0080\" got \"#ff008000\"",\
                    "rt_path expected \"#ff0080\" got \"#ff008000\"",\
                    "lit_space_str expected \"#ff0080\" got \"#ff008000\"",\
                    "con_space_str expected \"#ff0080\" got \"#ff008000\"")
            return list(\
                "lit_str expected \"#ff0080\" got \"#ff008000\"",\
                "con_str expected \"#ff0080\" got \"#ff008000\"",\
                "lit_named_str expected \"#ff0080\" got \"#ff008000\"",\
                "con_named_str expected \"#ff0080\" got \"#ff008000\"",\
                "lit_empty expected \"#ff0080\" got \"#ff008000\"",\
                "con_empty expected \"#ff0080\" got \"#ff008000\"",\
                "lit_path expected \"#ff0080\" got \"#ff008000\"",\
                "con_path expected \"#ff0080\" got \"#ff008000\"",\
                "lit_space_str expected \"#ff0080\" got \"#ff008000\"",\
                "con_space_str expected \"#ff0080\" got \"#ff008000\"")
        if("compiler/constfold/wide_shifts")
            return list(\
                "lit_shl_32 expected 0 got 1",\
                "lit_shl_33 expected 0 got 2",\
                "lit_shr_32 expected 0 got 8388609",\
                "lit_shr_33 expected 0 got 4194304",\
                "con_shl_32 expected 0 got 1",\
                "con_shl_33 expected 0 got 2",\
                "con_shr_32 expected 0 got 8388609",\
                "con_shr_33 expected 0 got 4194304",\
                "rt_shl_32 expected 0 got 1",\
                "rt_shl_33 expected 0 got 2",\
                "rt_shr_32 expected 0 got 8388609",\
                "rt_shr_33 expected 0 got 4194304")
        if("compiler/continuation/blank_lines")
            return list(\
                "!isnull(text2path(\"/datum/flatest_cont_b\")) expected 1 got 0",\
                "text2path(\"/datum/flatest_cont_a/datum/flatest_cont_b\") expected null got /datum/flatest_cont_a/datum/flatest_cont_b")
        if("compiler/division/default")
            if(DM_BUILD < 1690)
                return list("default_fraction() expected 7.5 got 75")
        if("compiler/division/global")
            if(DM_BUILD < 1691)
                return list("quotient expected 7.5 got 75")
        if("compiler/division/macro_member")
            if(DM_BUILD < 1690)
                return list("default_macro_member() expected 2 got 20")
        if("compiler/division/paren_default")
            if(DM_BUILD < 1690)
                return list("default_paren_nospace() expected 2 got 20")
        if("compiler/implied_type/astype_rhs_macro")
            return list(\
                "explicit_decl expected null got /datum/le_base/le_sub",\
                "explicit_assign expected null got /datum/le_base/le_sub")
        if("compiler/initial/global_and_local")
            return list(\
                "init_gt expected \"orig\" got \"changed\"",\
                "init_gn expected 5 got 3")
        if("compiler/initial/list_init_value")
            if(DM_BUILD < 1665)
                return list(\
                    "err_col expected \"\" got \"bad output value\"",\
                    "err_dot expected \"\" got \"bad output value\"",\
                    "isnull(l_dot) || islist(l_dot) expected 1 got 0",\
                    "isnull(l_col) || islist(l_col) expected 1 got 0")
            return list(\
                "isnull(l_dot) || islist(l_dot) expected 1 got 0",\
                "isnull(l_col) || islist(l_col) expected 1 got 0")
        if("compiler/initial/modified_type_path")
            return list(\
                "mod\[\"foo\"] expected \"changed\" got null",\
                "mod\[\"bar\"] expected \"bar\" got null")
        if("compiler/initial/wrong_runtime_type")
            return list(\
                "caught expected 1 got 0",\
                "err_msg expected \"undefined variable /datum/var/only_on_one\" got \"\"",\
                "got expected \"unset\" got null")
        if("compiler/macro/large_decimal_literal")
            if(DM_BUILD < 1644)
                return list(\
                    "CW6_N15 > 2147483647 expected 1 got 0",\
                    "CW6_N15 == expected_n15 expected 1 got 0",\
                    "CW6_N16 == 1e15 expected 1 got 0")
        if("compiler/macro/stringify_paste_order")
            return list(\
                "W6C_TOTEXT(W6C_SAYTWICE(hi)) expected \"hihi\" got \"W6C_SAYTWICE(hi)\"",\
                "W6C_EXPAND_TOTEXT(W6C_SAYTWICE(hi)) expected \"hihi\" got \"W6C_SAYTWICE(hi)\"")
        if("compiler/new/alist_index")
            var/kind = DM_BUILD < 1659 ? "/list" : "/alist"
            return list(\
                "new() called with an object of type [kind] instead of the type path itself",\
                "istype(direct, /datum/fm_class/beta) expected 1 got 0")
        if("compiler/new/list_index")
            return list(\
                "new() called with an object of type /list instead of the type path itself",\
                "istype(direct, /datum/fm_class/beta) expected 1 got 0")
        if("compiler/optimize/power")
            if(DM_BUILD == 1690)
                return list("power_restored(base) expected \"multiply\" got \"power\"")
        if("compiler/path/world_node")
            return list("a.plane expected 4999 got -10001")
        if("compiler/paths/text2path_proc_verb")
            return list(\
                "proc_container expected \"/mob/cw6_pv/proc\" got null",\
                "verb_container expected \"/mob/cw6_pv/verb\" got null")
        if("compiler/pragma/optimize_push")
            if(DM_BUILD == 1690)
                return list("le_pow_opt_popped(p) expected \"mul\" got \"pow:2\"")
        if("compiler/procs/global_override_order")
            return list("w6a_glob_ovr_rt() expected \"B\" got \"A\"")
        if("compiler/scope/global_through_null_parent")
            return list(\
                "z_err expected \"\" got \"Cannot read null.x\"",\
                "z_val expected 42 got null")
        if("compiler/scope/list")
            if(DM_BUILD < 1686)
                return list("islist(single) expected 1 got 0")
        if("compiler/typesof/top_level_verb")
            return list("/verb/w6a_top_verb in typesof(/verb) expected 1 got 0")
        if("compiler/vars/empty_icon_state")
            return list(\
                "decl_is_null expected 0 got 1",\
                "decl_is_text expected 1 got 0",\
                "decl_state expected \"\" got null",\
                "decl_states.len expected 1 got 3")
        if("compiler/vars/global_vs_scoped_statics")
            if(DM_BUILD == 1660 && world.system_type == "MS Windows")
                return list(\
                    "count_in_global expected 1 got 4",\
                    "a.w6c_type_only_static expected \"type_only\" got \"via_gvars_type\"",\
                    "w6c_proc_only_static_val() expected \"proc_only\" got \"via_gvars_proc\"")
            return list(\
                "count_in_global expected 1 got 4",\
                "\"w6c_type_only_static\" in global.vars expected 0 got 1",\
                "\"w6c_proc_only_static\" in global.vars expected 0 got 1",\
                "a.w6c_type_only_static expected \"type_only\" got \"via_gvars_type\"",\
                "w6c_proc_only_static_val() expected \"proc_only\" got \"via_gvars_proc\"")
        if("compiler/vars/param_leading_slash_var")
            if(DM_BUILD == 1660 && world.system_type == "MS Windows")
                return list("r expected 3 got null")
            return list(\
                "r expected 3 got null",\
                "\"w6a_leaked_2830750\" in global.vars expected 0 got 1")
        if("database/binding/large_numbers")
            return list(\
                "q.GetColumn(2) expected 8499999744 got null",\
                "q.GetColumn(3) expected 8499999744 got null",\
                "q.GetColumn(2) expected -8499999744 got null",\
                "q.GetColumn(3) expected -8499999744 got null")
        if("database/query/multi_statement")
            return list(\
                "got_row expected 1 got 0",\
                "cnt.GetColumn(1) expected 1 got 2",\
                "returned_id expected 1 got null")
        if("flow/calls_and_aliases")
            if(DM_BUILD <= 1672)
                return list(\
                    "a?.get_child(b.val).val expected 101 got 401",\
                    "ac1.val expected 30 got 101",\
                    "bc1.val expected 401 got 30",\
                    "ac1.val expected 70 got 101",\
                    "bc1.val expected 401 got 70",\
                    "bc1.val expected 401 got 70",\
                    "ac1.val expected 40 got 30",\
                    "bc1.val expected 401 got 40",\
                    "ac1.val expected 31 got 30",\
                    "a.val expected 50 got 31",\
                    "bc1.val expected 401 got 40",\
                    "Cannot read null.val")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1690)
                return list(\
                    "a?.get_child(b.val).val expected 101 got 401",\
                    "ac1.val expected 30 got 101",\
                    "bc1.val expected 401 got 30",\
                    "ac1.val expected 70 got 101",\
                    "bc1.val expected 401 got 70",\
                    "ac1.val expected 30 got 0",\
                    "bc1.val expected 401 got 70",\
                    "ac1.val expected 40 got 0",\
                    "bc1.val expected 401 got 40",\
                    "ac1.val expected 31 got 0",\
                    "a.val expected 50 got 31",\
                    "bc1.val expected 401 got 40",\
                    "Cannot read null.val")
        if("flow/del")
            if(DM_BUILD <= 1690)
                return list(\
                    "ac.del_slot expected null got /datum/flow_del_node",\
                    "flow_del_log.len >= 1 ? flow_del_log\[1] : null expected 107 got 902")
        if("flow/post_reads", "flow/ternary")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.val")
        if("flow/iteration/as_color_command_text")
            return list(\
                "color_vals.Join(\",\") expected \"alpha,beta\" got \"alpha,7,obj,beta\"",\
                "cmd_vals.Join(\",\") expected \"alpha,beta\" got \"alpha,7,obj,beta\"")
        if("flow/iteration/index_expr_guard")
            return list(\
                "visits expected 3 got 4",\
                "dest\[1] expected 6 got null")
        if("flow/safe_statics_and_nonstatic_scoped")
            if(DM_BUILD <= 1672)
                return list(\
                    "a.steps expected 1 got 0",\
                    "b.steps expected 0 got 1",\
                    "sb.val expected 5 got 0",\
                    "sb.val expected 30 got 0",\
                    "sb.val expected 35 got 5",\
                    "sb.val expected 35 got 5",\
                    "a?.child::tag_val expected \"sub_default\" got \"scoped_default\"",\
                    "got_sc expected \"sub_default\" got \"scoped_default\"",\
                    "a.val expected 105 got 35",\
                    "a.val expected 105 got 35",\
                    "ac.val expected 210 got 205",\
                    "a.val expected 105 got 35",\
                    "bc.val expected 500 got 505",\
                    "ac.val expected 5 got 0",\
                    "a.val expected 105 got 35",\
                    "ac.val expected 30 got 0",\
                    "a.val expected 105 got 30",\
                    "bc.val expected 500 got 505",\
                    "Cannot read null.child")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1690)
                return list(\
                    "a.steps expected 1 got 0",\
                    "b.steps expected 0 got 1",\
                    "a?.child::tag_val expected \"sub_default\" got \"scoped_default\"",\
                    "got_sc expected \"sub_default\" got \"scoped_default\"",\
                    "ac.val expected 210 got 205",\
                    "bc.val expected 500 got 505",\
                    "ac.val expected 30 got 5",\
                    "a.val expected 105 got 30",\
                    "bc.val expected 500 got 505",\
                    "Cannot read null.child")
        if("flow/src_and_builtins")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.name")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1691)
                return list(\
                    "pf.name expected \"from_b\" got \"\"",\
                    "q.name expected \"b_name\" got \"from_b\"",\
                    "pf2.name expected \"from_b\" got \"\"",\
                    "q.name expected \"b_name\" got \"from_b\"",\
                    "pf2.name expected \"from_b\" got \"alive\"",\
                    "q.name expected \"b_name\" got \"from_b\"",\
                    "world.name expected \"from_b\" got \"\"",\
                    "q.name expected \"b_name\" got \"from_b\"")
            if(DM_BUILD == 1692)
                return list(\
                    "tag expected \"from_b\" got null",\
                    "b.tag expected \"b_tag\" got \"from_b\"",\
                    "tag expected \"from_b\" got null",\
                    "b.tag expected \"b_tag\" got \"from_b\"",\
                    "name expected \"from_b\" got \"\"",\
                    "b.name expected \"b_name\" got \"from_b\"",\
                    "p.name expected \"from_b\" got \"\"",\
                    "q.name expected \"b_name\" got \"from_b\"",\
                    "p.desc expected \"from_b\" got \"\"",\
                    "q.desc expected \"b_desc\" got \"from_b\"",\
                    "p.name expected \"from_b\" got \"keep\"",\
                    "q.name expected \"b_name\" got \"from_b\"",\
                    "p.name expected \"from_b\" got \"\"",\
                    "q.name expected \"b_name\" got \"from_b\"",\
                    "world.name expected \"from_b\" got \"\"",\
                    "q.name expected \"b_name\" got \"from_b\"")
        if("icons/extract/missing_state_frame")
            return list(\
                "miss_pos.GetPixel(1, 1, \"\", NORTH) expected null got \"#0000ff\"",\
                "pos_f2.GetPixel(1, 1) != \"#00ff00\" expected 1 got 0",\
                "miss_named.GetPixel(1, 1, \"\", NORTH) expected null got \"#0000ff\"",\
                "named_f2.GetPixel(1, 1) != \"#00ff00\" expected 1 got 0")
        if("icons/extract/missing_state_no_default")
            return list(\
                "icon_states(miss_st).Join(\",\") expected \"only_a\" got \"only_a,only_b\"",\
                "md5(fcopy_rsc(miss_st)) == md5(file(path_st)) expected 1 got 0",\
                "icon_states(miss_dir).Join(\",\") expected \"only_a\" got \"\"",\
                "miss_dir.GetPixel(1, 1) expected \"#aa1122\" got null",\
                "md5(fcopy_rsc(miss_dir)) == md5(file(path_dir)) expected 1 got 0")
        if("icons/file/jpeg_dimensions")
            if(world.system_type != "MS Windows")
                return list(\
                    "jpg.Width() expected 16 got 0",\
                    "jpg.Height() expected 8 got 0")
        if("icons/gif/disposal_background")
            if(DM_BUILD < 1690)
                return list("gif.Width() expected 4 got 12")
        if("icons/mapcolors/rgba16")
            return list(\
                "list index out of bounds",\
                "ic.GetPixel(1, 1) expected \"#80808080\" got \"#808080\"")
        if("icons/size/empty")
            if(DM_BUILD >= 1690 && DM_BUILD < 1693)
                return list("bad vector", "height expected 0 got null")
        if("icons/states/remove_blanks_size")
            return list(\
                "single.Width() expected 8 got 0",\
                "single.Height() expected 8 got 0")
        if("json/control_characters/escape")
            if(DM_BUILD < 1690)
                return list("encoded expected \"\\\"\\\\u001b\\\"\" got \"\\\"\\\\udc1b\\\"\"")
        if("json/encode/mixed_numeric_keys")
            if(DM_BUILD < 1648)
                return list("encoded expected \"{\\\"test\\\":123,\\\"2\\\":null}\" got \"{\\\"test\\\":123,\\\"\\\":null}\"")
            return list("encoded expected \"{\\\"test\\\":123,\\\"2\\\":null}\" got \"{\\\"test\\\":123,2:null}\"")
        if("json/strict_special_numbers")
            return list(\
                "isnum(inf_val) expected 1 got 0",\
                "islist(inf_val) expected 0 got 1",\
                "isnum(nan_val) expected 1 got 0",\
                "islist(nan_val) expected 0 got 1")
        if("lists/branching_rhs_and_contexts", "lists/rhs_mutates_target", "lists/side_effects_once")
            if(DM_BUILD <= 1672)
                return list("cannot read from list")
        if("lists/call_arg_logical_receiver")
            if(DM_BUILD < 1691)
                return list(\
                    "idx_h_safe_call_arg_chain_z(sa, b1) expected 722 got 221",\
                    "idx_trace expected \"take:SA(211);take:SAS(115);take:SA(211);take2:SA(3,121)\" got \"take:SA(211);take:SAS(115);take:B1(211);take2:SA(3,121)\"")
            if(DM_BUILD == 1691)
                return list(\
                    "Cannot read null.idx_y",\
                    "a1.idx_x expected 111 got 0",\
                    "idx_trace expected \"take:OUT(111);take:OUT(105)\" got \"take:OUT(105)\"",\
                    "Cannot read null.idx_y",\
                    "o.idx_x expected 511 got 0",\
                    "idx_trace expected \"take:OUT(211);take:OUT(211);take:OUT(211);take:OUT(511)\" got \"take:OUT(211);take:OUT(211);take:OUT(211)\"",\
                    "b1.idx_x expected 211 got 111",\
                    "idx_trace expected \"take:SA(211);take:SA(205)\" got \"take:SA(111);take:SA(205)\"",\
                    "b1.idx_x expected 211 got 111",\
                    "idx_trace expected \"take:SA(211);take:SA(0)\" got \"take:SA(111);take:SA(0)\"",\
                    "idx_trace expected \"take:SA(211);take:SAS(115);take:SA(211);take2:SA(3,121)\" got \"take:SA(111);take:SAS(115);take:SA(111);take2:SA(3,121)\"")
        if("lists/calls_after_index")
            if(DM_BUILD <= 1690)
                return list("list index out of bounds")
        if("lists/create/mixed_repeated_keys")
            return list(\
                "err1 expected \"\" got \"list index out of bounds\"",\
                "islist(b1) expected 1 got 0",\
                "err2 expected \"\" got \"list index out of bounds\"",\
                "islist(b2) expected 1 got 0",\
                "err3 expected \"\" got \"list index out of bounds\"",\
                "islist(b3) expected 1 got 0")
        if("lists/find/nested")
            if(DM_BUILD >= 1674 && DM_BUILD <= 1688)
                return list("e1 ~= e2 expected 1 got 0")
        if("lists/index/datum_rejected")
            if(DM_BUILD < 1641)
                return list(\
                    "caught expected 1 got 0",\
                    "read_val expected null got 42")
        if("lists/index/null_write")
            return list("null_reported expected \"null\" got \"cannot write to indexed value in this type of list\"")
        if("lists/list_object_keys")
            if(DM_BUILD <= 1672)
                return list("bad index")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1684)
                return list(\
                    "idx_h_objkey_safe_field_add(a, k1, b, k2) expected 95 got 30",\
                    "a.idx_map\[k1] expected 95 got 65")
        if("lists/list_of_objects")
            if(DM_BUILD <= 1690)
                return list("Cannot modify null.idx_x.")
        if("lists/list_of_objects_assign_into")
            return list("rv expected 90 got 901")
        if("lists/list_of_objects_deep_compound")
            if(DM_BUILD <= 1690)
                return list(\
                    "r_add expected 27 got 901",\
                    "r_sub expected 16 got 901",\
                    "r_mul expected 42 got 901",\
                    "r_div expected 9 got 901",\
                    "r_mod expected 5 got 901",\
                    "r_fmod expected 3 got 901",\
                    "r_and expected 10 got 901",\
                    "r_or expected 15 got 901",\
                    "r_xor expected 11 got 901",\
                    "r_shl expected 20 got 901",\
                    "r_shr expected 7 got 901",\
                    "r_safe_ai expected 32 got 13",\
                    "ax_ch.idx_x expected 32 got 13",\
                    "list index out of bounds")
            if(DM_BUILD >= 1691)
                return list(\
                    "r_add expected 27 got 901",\
                    "r_sub expected 16 got 901",\
                    "r_mul expected 42 got 901",\
                    "r_div expected 9 got 901",\
                    "r_mod expected 5 got 901",\
                    "r_fmod expected 3 got 901",\
                    "r_and expected 10 got 901",\
                    "r_or expected 15 got 901",\
                    "r_xor expected 11 got 901",\
                    "r_shl expected 20 got 901",\
                    "r_shr expected 7 got 901",\
                    "r_safe_ai expected 32 got 901",\
                    "r_safe_add expected 22 got 901")
        if("lists/nested_2d_lists", "lists/safe_list_ops")
            if(DM_BUILD <= 1684)
                return list("cannot read from list")
        if("lists/locate/base_types")
            return list(\
                "oa == o1 expected 1 got 0",\
                "oa_t == o1 expected 1 got 0",\
                "ma == m1 expected 1 got 0",\
                "ma_t == m1 expected 1 got 0",\
                "toa == o1 expected 1 got 0",\
                "tma == m1 expected 1 got 0")
        if("lists/nested_list_assign")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.idx_list")
        if("lists/pairs/plain")
            if(DM_BUILD == 1648)
                return list("count expected 2 got 0")
        if("lists/pairs/targets")
            if(DM_BUILD >= 1648 && DM_BUILD < 1670)
                return list("bad index")
        if("lists/safe_assign_into_targets")
            if(DM_BUILD < 1691)
                return list(\
                    "Cannot read null.idx_x",\
                    "Cannot read null.idx_x",\
                    "Cannot read null.idx_child",\
                    "Cannot read null.idx_list",\
                    "Cannot execute null.idx hop().",\
                    "p.idx_x expected 1 got 20",\
                    "p.idx_child.idx_x expected 20 got 2",\
                    "p.idx_x expected 1 got 25",\
                    "p.idx_child.idx_x expected 20 got 2",\
                    "p.idx_child.idx_child.idx_x expected 25 got 901",\
                    "p.idx_x expected 1 got 70",\
                    "p.idx_child.idx_x expected 70 got 2",\
                    "cannot read from list",\
                    "a.idx_list\[1] expected 50 got 5",\
                    "cannot read from list",\
                    "a.idx_list\[2] expected 88 got 6",\
                    "a.idx_list\[1] expected 50 got 5",\
                    "a.idx_x expected 1 got 40",\
                    "el.idx_x expected 40 got 2",\
                    "a.idx_x expected 1 got 41",\
                    "el.idx_x expected 41 got 2",\
                    "a1.idx_x expected 1 got 30",\
                    "a3.idx_x expected 30 got 3",\
                    "a1.idx_x expected 1 got 31",\
                    "a3.idx_x expected 31 got 3",\
                    "cannot read from list",\
                    "a2.idx_list\[1] expected 60 got 9")
        if("lists/safe_call_arg_clobber")
            if(DM_BUILD <= 1690)
                return list(\
                    "idx_h_sc_call_arg_read(a, b) expected 101 got 202",\
                    "idx_trace expected \"take:A(7)\" got \"take:B(7)\"",\
                    "an.idx_x expected 77 got 101",\
                    "bn.idx_x expected 202 got 77",\
                    "idx_trace expected \"take:A(7)\" got \"take:B(7)\"",\
                    "an.idx_x expected 88 got 101",\
                    "bn.idx_x expected 202 got 88",\
                    "an.idx_x expected 99 got 101",\
                    "bn.idx_x expected 202 got 99",\
                    "idx_trace expected \"take:A(7);take:A(7)\" got \"take:B(7);take:B(7)\"",\
                    "undefined proc or verb /list/idx hop().")
        if("lists/safe_list_element_chains")
            if(DM_BUILD <= 1672)
                return list(\
                    "el.idx_x expected 77 got 0",\
                    "list index out of bounds")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list("list index out of bounds")
        if("lists/safe_multi_field_canary")
            if(DM_BUILD <= 1690)
                return list(\
                    "p.idx_child.idx_x expected 222 got 0",\
                    "p.idx_child.idx_child.idx_x expected 901 got 222",\
                    "Cannot modify null.idx_x.")
        if("lists/safe_nested_mixes")
            if(DM_BUILD < 1673)
                return list(\
                    "Cannot read null.idx_x",\
                    "Cannot read null.idx_x",\
                    "a2.idx_x expected null got 0",\
                    "Cannot read null.idx_x",\
                    "a4.idx_x expected null got 105",\
                    "pa.idx_child.idx_x expected 333 got 0",\
                    "pb.idx_child.idx_x expected 333 got 0",\
                    "pa.idx_child.idx_child.idx_x expected 901 got 333",\
                    "pb.idx_child.idx_child.idx_x expected 901 got 333",\
                    "p2.idx_child.idx_x expected 111 got 0",\
                    "p2.idx_child.idx_child.idx_x expected 901 got 111",\
                    "Cannot read null.idx_list",\
                    "cannot read from list",\
                    "la.idx_list\[1] expected null got 0",\
                    "cannot read from list",\
                    "la.idx_list\[1] expected 311 got 0",\
                    "lb.idx_list\[1] expected 311 got 0",\
                    "Cannot read null.idx_x")
            if(DM_BUILD >= 1673 && DM_BUILD < 1691)
                return list(\
                    "pa.idx_child.idx_x expected 333 got 0",\
                    "pb.idx_child.idx_x expected 333 got 0",\
                    "pa.idx_child.idx_child.idx_x expected 901 got 333",\
                    "pb.idx_child.idx_child.idx_x expected 901 got 333",\
                    "p2.idx_child.idx_x expected 111 got 0",\
                    "p2.idx_child.idx_child.idx_x expected 901 got 111")
        if("lists/safe_null_skips")
            if(DM_BUILD <= 1690)
                return list("cannot read from list")
        if("lists/special/locate_ref_vars")
            return list(\
                "is_list expected 1 got 0",\
                "got_name expected \"locate_ref_vars_sentinel\" got null")
        if("lists/special/vars_enumeration")
            if(world.system_type == "MS Windows" && DM_BUILD == 1660)
                return list(\
                    "\"screen_loc\" in m.vars expected 1 got 0",\
                    "\"animate_movement\" in m.vars expected 1 got 0",\
                    "\"mouse_opacity\" in m.vars expected 1 got 0",\
                    "\"screen_loc\" in o.vars expected 1 got 0",\
                    "\"animate_movement\" in o.vars expected 1 got 0",\
                    "\"mouse_opacity\" in o.vars expected 1 got 0")
        if("lists/values/cut")
            if(DM_BUILD >= 1648 && DM_BUILD < 1688)
                return list("refcount(key) expected 1 got 3")
        if("lists/values/cut_over_copy")
            if(DM_BUILD >= 1648 && DM_BUILD < 1688)
                return list(\
                    "refcount(key) - before expected 1 got 2",\
                    "refcount(key) - before expected 0 got 1")
        if("lists/values/cut_plain")
            if(DM_BUILD >= 1648)
                return list(\
                    "values_cut_over(plain1, 0) expected 0 got 3",\
                    "plain1.len expected 3 got 0",\
                    "values_cut_under(plain2, 0) expected 0 got 2",\
                    "plain2.len expected 2 got 0")
        if("lists/values/cut_under_copy")
            if(DM_BUILD >= 1648 && DM_BUILD < 1688)
                return list(\
                    "refcount(key) - before expected 1 got 2",\
                    "refcount(key) - before expected 0 got 1")
        if("lists/vars_access")
            if(DM_BUILD <= 1690)
                return list("Cannot read null.vars")
        if("lists/write/rejected")
            if(DM_BUILD < 1688)
                return list("refcount(value) expected 1 got 2")
        if("lists/write/rejected_null")
            if(DM_BUILD < 1688)
                return list("refcount(value) expected 1 got 2")
        if("lists/write/rejected_readonly")
            if(DM_BUILD < 1688)
                return list("refcount(value) expected 1 got 2")
        if("math/color/clamp")
            if(DM_BUILD <= 1656)
                var/low = world.system_type == "MS Windows" ? "#7f8081" : "#808081"
                return list(\
                    "rgb(30, 50, 150, space = space) expected \"#ffbf80\" got \"#ffffbf\"",\
                    "rgb(30, 150, 50, space = space) expected \"#804000\" got \"#802000\"",\
                    "rgb(30, -1, 50, space = space) expected \"#808080\" got \"[low]\"")
        if("math/color/gradient_loop_negative")
            return list("gradient(looped, -0.25) expected \"#3fbf00\" got \"#ff0000\"")
        if("math/color/gradient_omitted_color")
            return list(\
                "gradient(bands, 0.35) expected \"#ffff00\" got \"#7f7f007f\"",\
                "gradient(bands, 0.4) expected \"#ffff00\" got \"#00000000\"",\
                "gradient(bands, 0.65) expected \"#008000\" got \"#0040007f\"",\
                "gradient(bands, 0.7) expected \"#008000\" got \"#00000000\"")
        if("math/color/hcy")
            return list(\
                "rgb(30, 150, 50, space = space) expected \"#dd6e00\" got \"#ff6600\"",\
                "rgb(30, -1, 50, space = space) expected \"#808080\" got \"#7f8081\"")
        if("math/color/rgb_null_alpha")
            if(DM_BUILD < 1693)
                return list("rgb(0, 100, 50, null, COLORSPACE_HSL) expected \"#ff0000\" got \"#ff000000\"")
        if("math/color/rgb_null_alpha_runtime")
            if(DM_BUILD < 1693)
                return list(\
                    "rgb(255, 0, 0, null) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(255, 0, 0, alpha = null) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(255, 0, 0, a) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(255, 0, 0, alpha = a) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(r, 0, 0, null) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(r, 0, 0, alpha = null) expected \"#ff0000\" got \"#ff000000\"")
            if(DM_BUILD < 1694)
                return list(\
                    "rgb(255, 0, 0, a) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(255, 0, 0, alpha = a) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(r, 0, 0, null) expected \"#ff0000\" got \"#ff000000\"",\
                    "rgb(r, 0, 0, alpha = null) expected \"#ff0000\" got \"#ff000000\"")
        if("math/format/radix_leading_space_neg")
            return list("text2num(\"  -ff\", 16) expected -255 got 4294967040")
        if("math/format/radix_unsigned")
            if(DM_BUILD <= 1643)
                return list("lowertext(num2text(4294967040, 8, 16)) expected \"ffffff00\" got \"80000000\"")
        if("math/infinity/constant")
            if((DM_BUILD >= 1648 && DM_BUILD < 1670) || DM_BUILD == 1671)
                return list("isinf(1.#INF) expected 1 got 0", "isnan(1.#IND) expected 1 got 0")
        if("math/literals/large")
            if(DM_BUILD < 1644)
                return list(\
                    "4294967296 expected 4294967296 got 2147483648",\
                    "-4294967296 expected -4294967296 got -2147483648")
        if("math/literals/large_hex")
            if(DM_BUILD < 1644)
                return list(\
                    "10000000000 expected 10000000000 got 2147483648",\
                    "-10000000000 expected -10000000000 got -2147483648",\
                    "0x100000000 expected 4294967296 got 2147483648",\
                    "-0x100000000 expected -4294967296 got -2147483648")
            if(DM_BUILD >= 1644)
                return list(\
                    "0x100000000 expected 4294967296 got 1.15292150461e+18",\
                    "-0x100000000 expected -4294967296 got -1.15292150461e+18")
        if("math/literals/large_member")
            if(DM_BUILD < 1644)
                return list(\
                    "holder.as_int expected 6.0000001065e+12 got 2147483648",\
                    "holder.as_int > 2 ** 31 expected 1 got 0")
        if("math/matrix/composition_and_inverse")
            if(DM_BUILD == 1674)
                return list("orig ~= copied expected 1 got 0")
        if("math/matrix/constructors")
            if(DM_BUILD == 1674)
                return list("r ~= r_ref expected 1 got 0")
        if("math/matrix/equality")
            if(DM_BUILD == 1674)
                return list(\
                    "a ~= b expected 1 got 0",\
                    "a ~! b expected 0 got 1")
        if("math/matrix/equality_fields")
            if(DM_BUILD == 1674)
                var/list/expected = list()
                for(var/i = 1 to 6)
                    expected += "left ~= right expected 1 got 0"
                    expected += "right ~= left expected 1 got 0"
                    expected += "left ~! right expected 0 got 1"
                    expected += "right ~! left expected 0 got 1"
                return expected
        if("math/matrix/operators")
            if(DM_BUILD == 1674)
                return list(\
                    "divd ~= a expected 1 got 0",\
                    "m ~= sum expected 1 got 0",\
                    "m ~= a expected 1 got 0",\
                    "m ~= scaled expected 1 got 0",\
                    "m ~= a expected 1 got 0")
        if("math/random/generator_color_text")
            return list("second > first expected 1 got 0")
        if("math/random/generator_edges")
            var/message = "Undefined operation: generator(\\\"num\\\", 4, 4, UNIFO... / generator(\\\"num\\\", 2, 2, UNIFO... (/generator)"
            if(DM_BUILD >= 1648 && DM_BUILD <= 1689)
                return list("uncaught [message]", "(g4 / g2)?.Rand() expected 2 got null")
            return list(message)
        if("math/range/lerp_clamp_edges")
            if(DM_BUILD == 1674)
                return list(\
                    "l0 ~= id_m expected 1 got 0",\
                    "l1 ~= tr_m expected 1 got 0",\
                    "lmid ~= exp_t expected 1 got 0",\
                    "imid ~= exp_t expected 1 got 0",\
                    "ls_mid ~= exp_s expected 1 got 0",\
                    "is_mid ~= exp_s expected 1 got 0")
        if("math/turn/generator")
            if(DM_BUILD >= 1648)
                return list("round(mut.y, 0.0625) expected -2 got 2")
            return list("round(mut\[2], 0.0625) expected -2 got 2")
        if("math/turn/generator_angle")
            if(DM_BUILD < 1689)
                return list(\
                    "round(p\[1], 0.01) expected 4.23999977112 got -4.23999977112",\
                    "bad turn")
            return list(\
                "round(p\[1], 0.01) expected 4.23999977112 got -4.23999977112",\
                "round(tp\[1], 0.01) expected 4.23999977112 got -4.23999977112")
        if("math/turn/generator_proc")
            if(DM_BUILD < 1689)
                return list("bad turn")
            return list("round(rot\[2], 0.0625) expected -2 got 2")
        if("math/turn/vector_3d")
            return list(\
                "round(rot_fn.y, 0.0625) expected -1 got 1",\
                "round(rot_m.y, 0.0625) expected 1 got -1",\
                "round(y_rot.x, 0.0625) expected -1 got 1")
        if("movement/area/exit")
            if(DM_BUILD < 1683)
                return list("start.exits expected 1 got 0")
        if("movement/area/exit_turf")
            if(DM_BUILD < 1683)
                return list(\
                    "area_a.exits expected 1 got 0",\
                    "area_b.exits expected 1 got 0")
        if("movement/bounds/contains")
            if(DM_BUILD < 1642)
                return list("o in next expected 1 got 0")
        if("movement/bounds/overhang_contents")
            if(DM_BUILD < 1642)
                return list(\
                    "o in next expected 1 got 0",\
                    "o in next.contents expected 1 got 0")
        if("movement/grid/paths")
            if(DM_BUILD == 1645)
                return list("o.loc == t expected 1 got 0")
        if("movement/grid/step_from_turf")
            return list("get_step_to(start, goal) expected /turf(3,6,1) got null")
        if("movement/path/diagonal")
            if(DM_BUILD < 1678)
                return list("mover.loc == goal expected 1 got 0")
        if("movement/path/obstacle")
            if(DM_BUILD == 1645)
                return list("mover.loc == goal expected 1 got 0")
        if("movement/path/occupied_then_empty")
            if(DM_BUILD == 1645)
                return list(\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)",\
                    "m.loc expected /turf(6,4,1) got /turf(5,4,1)")
        if("movement/path/walk_obstacle")
            if(DM_BUILD == 1645)
                return list("m.loc expected /turf(6,4,1) got /turf(5,4,1)")
        if("movement/pixloc/assign")
            if(DM_BUILD >= 1648 && DM_BUILD < 1650)
                return list(\
                    "o.step_x expected 2 got 10",\
                    "o.step_y expected 3 got 7")
        if("movement/pixloc/assign_and_new_bounds")
            if(DM_BUILD >= 1648 && DM_BUILD < 1650)
                return list(\
                    "dst_sw_x expected 112 got 106",\
                    "dst_sw_y expected 112 got 108")
            if(DM_BUILD >= 1650)
                return list(\
                    "born_sw_x expected 112 got 118",\
                    "born_sw_y expected 112 got 116")
        if("movement/pixloc/bounds")
            if(DM_BUILD >= 1648 && DM_BUILD < 1650)
                return list(\
                    "base.step_x expected 8 got 0",\
                    "base.step_y expected 4 got 0")
        if("movement/pixloc/move_vector_bounds")
            if(DM_BUILD == 1648)
                return list(\
                    "cx expected 83 got 89",\
                    "cy expected 82 got 86")
            if(DM_BUILD == 1649)
                return list(\
                    "ax expected 83 got 77",\
                    "ay expected 82 got 78")
        if("movement/pixloc/normalize")
            if(DM_BUILD >= 1648 && DM_BUILD < 1660)
                return list(\
                    "p.loc == locate(1, 2, 1) expected 1 got 0",\
                    "p.step_y expected 16 got 48")
        if("movement/vector/direction")
            if(DM_BUILD >= 1648 && DM_BUILD < 1650)
                return list(\
                    "o.dir expected 5 got 2",\
                    "o.dir expected 5 got 2",\
                    "o.dir expected 5 got 2",\
                    "o.dir expected 5 got 2")
            if(DM_BUILD >= 1650 && DM_BUILD < 1660)
                return list("o.dir expected 5 got 10")
        if("movement/vector/step_direction")
            if(DM_BUILD >= 1648 && DM_BUILD < 1650)
                return list(\
                    "o.dir expected 5 got 2",\
                    "o.dir expected 5 got 4",\
                    "o.dir expected 5 got 4",\
                    "o.dir expected 5 got 1",\
                    "o.dir expected 5 got 1",\
                    "o.dir expected 5 got 4")
            if(DM_BUILD >= 1650 && DM_BUILD < 1660)
                return list(\
                    "o.dir expected 5 got 8",\
                    "o.dir expected 5 got 2",\
                    "o.dir expected 5 got 8")
        if("movement/vector/walk_direction")
            if(DM_BUILD >= 1648 && DM_BUILD < 1650)
                return list("bad_dirs expected 0 got 3")
            if(DM_BUILD >= 1650 && DM_BUILD < 1660)
                return list("bad_dirs expected 0 got 2")
        if("operators/arithmetic/null_div_zero_runtime")
            return list(\
                "err_null expected \"Division by zero\" got null",\
                "res_null expected \"unset\" got 0")
        if("operators/arithmetic/zero_div_null")
            if(DM_VERSION < 516 || (DM_VERSION == 516 && DM_BUILD < 1673))
                return list(\
                    "res_lit expected null got 0",\
                    "isnum(res_lit) expected 0 got 1",\
                    "err_lit expected \"Undefined operation: 0 / null\" got null",\
                    "res_n_lt_s expected null got 0",\
                    "err_n_lt_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null",\
                    "res_n_gt_s expected null got 0",\
                    "err_n_gt_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null",\
                    "res_n_le_s expected null got 1",\
                    "err_n_le_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null",\
                    "res_n_ge_s expected null got 1",\
                    "err_n_ge_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null")
            return list(\
                "res_n_lt_s expected null got 0",\
                "err_n_lt_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null",\
                "res_n_gt_s expected null got 0",\
                "err_n_gt_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null",\
                "res_n_le_s expected null got 1",\
                "err_n_le_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null",\
                "res_n_ge_s expected null got 1",\
                "err_n_ge_s expected \"type mismatch: cannot compare \\\"\\\" to 0\" got null")
        if("operators/assign/shift")
            if(DM_BUILD < 1690)
                return list(\
                    "(a <<= 2) expected 24 got /datum/operand",\
                    "a expected 24 got /datum/operand",\
                    "(b >>= 1) expected 3 got /datum/operand",\
                    "b expected 3 got /datum/operand")
        if("operators/assign/shift_left_fallback")
            if(DM_BUILD < 1690)
                return list(\
                    "cur != original expected 1 got 0",\
                    "cur.offset expected 7 got 10")
        if("operators/assign/shift_right_fallback")
            if(DM_BUILD < 1690)
                return list(\
                    "cur != original expected 1 got 0",\
                    "cur.offset expected 15 got 10")
        if("operators/compare/equivalence")
            if(DM_BUILD >= 1674 && DM_BUILD < 1689)
                return list(\
                    "a ~= 5 expected 0 got 1",\
                    "a ~! 3 expected 0 got 1")
        if("operators/compare/equivalence_dispatch")
            if(DM_VERSION == 515)
                return list(\
                    "eq_t.calls expected 1 got 5",\
                    "eq_t.calls expected 2 got 6",\
                    "eq_f.calls expected 1 got 4",\
                    "eq_f.calls expected 2 got 5",\
                    "neq_t.calls expected 2 got 6",\
                    "neq_f.calls expected 2 got 5",\
                    "both_one.trace expected \"E\" got \"EEEEE\"",\
                    "both_one.trace expected \"EN\" got \"EEEEEN\"",\
                    "both_zero.trace expected \"E\" got \"EEEE\"",\
                    "both_zero.trace expected \"EN\" got \"EEEEN\"")
            if(DM_BUILD >= 1674 && DM_BUILD < 1689)
                return list(\
                    "eq_t ~= 3 expected 1 got 0",\
                    "eq_t ~! 3 expected 0 got 1",\
                    "neq_t ~! 3 expected 1 got 0",\
                    "neq_t ~= 3 expected 0 got 1",\
                    "both_one.trace expected \"E\" got \"N\"",\
                    "both_one.trace expected \"EN\" got \"NE\"",\
                    "both_zero ~= 3 expected 0 got 1",\
                    "both_zero.trace expected \"E\" got \"N\"",\
                    "both_zero ~! 3 expected 0 got 1",\
                    "both_zero.trace expected \"EN\" got \"NE\"")
        if("operators/compare/instance_rhs")
            if(DM_BUILD < 1648)
                return list(\
                    "fl_expect_cmp_error(3, empty, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(-1, empty, \"<\") expected \"ERR\" got \"VAL:-1\"",\
                    "fl_expect_cmp_error(3, empty, \">\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, empty, \"<=\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, empty, \">=\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, assoc, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, m, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, d, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(\"abc\", empty, \"<\") expected \"ERR\" got \"VAL:\\\"abc\\\"\"",\
                    "fl_expect_cmp_error(\"abc\", d, \">\") expected \"ERR\" got \"VAL:\\\"abc\\\"\"")
            if(DM_BUILD >= 1648)
                return list(\
                    "fl_expect_cmp_error(3, empty, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(-1, empty, \"<\") expected \"ERR\" got \"VAL:-1\"",\
                    "fl_expect_cmp_error(3, empty, \">\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, empty, \"<=\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, empty, \">=\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, assoc, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, m, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, d, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(\"abc\", empty, \"<\") expected \"ERR\" got \"VAL:\\\"abc\\\"\"",\
                    "fl_expect_cmp_error(\"abc\", d, \">\") expected \"ERR\" got \"VAL:\\\"abc\\\"\"",\
                    "fl_expect_cmp_error(3, al, \"<\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(3, empty, \"<=>\") expected \"ERR\" got \"VAL:3\"",\
                    "fl_expect_cmp_error(\"abc\", d, \"<=>\") expected \"ERR\" got \"VAL:\\\"abc\\\"\"")
        if("operators/io/error_arg_release")
            if(DM_BUILD < 1693)
                return list(\
                    "refcount(a) - before_a expected 0 got 3",\
                    "refcount(b) - before_b expected 0 got 3")
        if("operators/io/infix_error_release")
            if(DM_BUILD == 1665)
                return list(\
                    "caught expected 3 got 0",\
                    "refcount(sink) - before_sink expected 0 got 3")
            if(DM_BUILD >= 1652 && DM_BUILD < 1690)
                return list(\
                    "uncaught bad output value",\
                    "uncaught bad output value",\
                    "uncaught bad output value",\
                    "caught expected 3 got 0",\
                    "refcount(sink) - before_sink expected 0 got 3")
            if(DM_BUILD >= 1690 && DM_BUILD < 1693)
                return list("refcount(sink) - before_sink expected 0 got 3")
        if("operators/output/value_error")
            if(DM_BUILD == 1665)
                return list("message expected \"bad output value\" got null")
            if(DM_BUILD < 1693)
                return list("refcount(target) - before expected 0 got 1")
        if("operators/overload/equiv_self_identity")
            if(DM_BUILD >= 1674 && DM_BUILD <= 1688)
                return list(\
                    "t1 ~= t2 expected 0 got 1",\
                    "a1 ~= a2 expected 0 got 1")
        if("operators/step/statement")
            if(DM_BUILD < 1691)
                return list(\
                    "a == 4 expected 1 got 0",\
                    "b == 2 expected 1 got 0",\
                    "c == 4 expected 1 got 0",\
                    "d == 2 expected 1 got 0")
        if("operators/step/statement_datum")
            if(DM_BUILD < 1690)
                return list(\
                    "cur != original expected 1 got 0",\
                    "next_val expected 4 got 3")
            if(DM_BUILD == 1690)
                return list(\
                    "istype(cur, /datum/operand/step) expected 1 got 0",\
                    "next_val expected 4 got null")
        if("operators/throw")
            if(DM_BUILD >= 1648 && DM_BUILD < 1690)
                return list(\
                    "uncaught \"sum\"",\
                    "result expected \"sum\" got null")
        if("operators/turn")
            if(DM_BUILD < 1689)
                return repeated_failure("bad turn", 2)
        if("operators/turn/mob_area")
            if(DM_BUILD < 1689)
                return list(\
                    "bad turn",\
                    "m.calls expected 1 got 0",\
                    "bad turn",\
                    "m.calls expected 1 got 0",\
                    "a.calls expected 1 got 0")
        if("perception/view/asymmetric_viewers_hearers")
            return list(\
                "v_b_in_a expected 1 got 0",\
                "v_a_in_b expected 0 got 1",\
                "h_b_in_a expected 1 got 0",\
                "h_a_in_b expected 0 got 1")
        if("perception/visibility/infrared")
            return list("ir_mid in view(6, viewer) expected 1 got 0", "viewer in viewers(6, ir_mid) expected 1 got 0")
        if("perception/visibility/invisibility")
            return list("target_obj in view(4, viewer) expected 0 got 1", "viewer in viewers(4, target_obj) expected 0 got 1")
        if("pointers/guard_isnull_workarounds")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "r3 expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "c2 expected 1 got 0",\
                    "local_b expected 200 got 277")
        if("pointers/ordinary/assign_add_into")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "r2 expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77")
        if("pointers/ordinary/colon_hops_nested_del")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_o expected 107 got 30",\
                    "Cannot read null.p")
        if("pointers/ordinary/colon_hops_nested_del/call_deref")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 77 got 10",\
                    "*ptr_a expected 77 got 10",\
                    "bad pointer")
        if("pointers/ordinary/compounds")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 77 got 100",\
                    "local_b expected 200 got 177",\
                    "rmul expected 42 got 1400",\
                    "local_a expected 42 got 6",\
                    "local_b expected 200 got 1400",\
                    "local_a expected 21 got 84",\
                    "local_b expected 200 got 50",\
                    "local_a expected 5 got 29",\
                    "local_b expected 200 got 2",\
                    "local_a expected 6 got 15",\
                    "local_b expected 200 got 0",\
                    "local_a expected 13 got 8",\
                    "local_b expected 200 got 205",\
                    "local_a expected 6 got 12",\
                    "local_b expected 200 got 194",\
                    "local_a expected 12 got 3",\
                    "local_b expected 200 got 800",\
                    "local_a expected 5 got 20",\
                    "local_b expected 200 got 50")
        if("pointers/ordinary/field_list_add")
            if(DM_BUILD >= 1673)
                return list("bad index", "local_a expected 87 got 10")
        if("pointers/ordinary/field_list_assign")
            if(DM_BUILD >= 1668)
                return list("bad index", "local_a expected 77 got 10")
        if("pointers/ordinary/field_list_deref", "pointers/ordinary/list_var_deref")
            if(DM_BUILD >= 1668)
                return list(\
                    "bad index",\
                    "val expected 10 got null")
        if("pointers/ordinary/logical_and_cache")
            if(DM_BUILD < 1668)
                return list(\
                    "Cannot read null.p",\
                    "local_a expected 77 got 0",\
                    "Cannot read null.p",\
                    "Cannot read null.p",\
                    "local_a expected 77 got 0",\
                    "Cannot read null.p",\
                    "Cannot read null.p",\
                    "Cannot read null.p",\
                    "ptr_call_count expected 1 got 0",\
                    "local_a expected 77 got 0",\
                    "Cannot read null.p",\
                    "local_a expected 77 got 10",\
                    "Cannot read null.p",\
                    "Cannot read null.p",\
                    "local_a expected 77 got 10",\
                    "Cannot read null.p",\
                    "Cannot read null.p",\
                    "Cannot read null.p",\
                    "ptr_call_count expected 1 got 0",\
                    "local_a expected 77 got 10",\
                    "Cannot read null.p",\
                    "local_o expected 88 got 0")
        if("pointers/ordinary/src_dispatch")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "Cannot read null.p")
            if(DM_BUILD == 1691)
                return list("Cannot read null.x")
        if("pointers/safe/assign_into")
            if(DM_BUILD <= 1690)
                return list("Cannot read null.p")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
        if("pointers/safe/call_deref")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_bo expected 230 got 307")
            if(DM_BUILD == 1690)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_bo expected 230 got 307")
        if("pointers/safe/colon_assign_add")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
            if(DM_BUILD >= 1668 && DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "ptr_op_colon_val_add(a, b) expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
            if(DM_BUILD == 1690)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "ptr_op_colon_val_add(a, b) expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "ptr_op_colon_val_add(a, b) expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
        if("pointers/safe/colon_into_logical_del")
            if(DM_BUILD <= 1690)
                return list("Cannot read null.p")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77")
        if("pointers/safe/dot_add_stmt")
            if(DM_BUILD >= 1668 && DM_BUILD < 1693)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "fa.x expected 87 got 10",\
                    "fb.x expected 200 got 277",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 277")
        if("pointers/safe/dot_add_val")
            if(DM_BUILD >= 1668 && DM_BUILD < 1693)
                return list(\
                    "r1 expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 277")
        if("pointers/safe/dot_assign_stmt")
            if(DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "fa.x expected 77 got 12",\
                    "fb.x expected 212 got 77",\
                    "la\[1] expected 77 got 14",\
                    "lb\[1] expected 214 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "fa.x expected 77 got 12",\
                    "fb.x expected 212 got 77",\
                    "la\[1] expected 77 got 14",\
                    "lb\[1] expected 214 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
        if("pointers/safe/dot_assign_val")
            if(DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
        if("pointers/safe/dot_compounds")
            if(DM_BUILD >= 1668 && DM_BUILD < 1693)
                return list(\
                    "local_a expected 77 got 100",\
                    "local_b expected 200 got 177",\
                    "rmul expected 42 got 1400",\
                    "local_a expected 42 got 6",\
                    "local_b expected 200 got 1400",\
                    "local_a expected 21 got 84",\
                    "local_b expected 200 got 50",\
                    "local_a expected 5 got 29",\
                    "local_b expected 200 got 2",\
                    "local_a expected 6 got 15",\
                    "local_b expected 200 got 0",\
                    "local_a expected 13 got 8",\
                    "local_b expected 200 got 205",\
                    "local_a expected 6 got 12",\
                    "local_b expected 200 got 194",\
                    "local_a expected 12 got 3",\
                    "local_b expected 200 got 800",\
                    "local_a expected 5 got 20",\
                    "local_b expected 200 got 50")
        if("pointers/safe/dot_logical_and", "pointers/safe/dot_logical_or")
            if(DM_BUILD <= 1672)
                return list("Cannot read null.p")
        if("pointers/safe/dot_post_inc_dec")
            if(DM_BUILD <= 1690)
                return list(\
                    "ptr_sd_post_inc_call_arg(a, b) expected 21 got 400",\
                    "ao.n expected 22 got 21",\
                    "bo.n expected 400 got 401")
        if("pointers/safe/dot_pre_inc_dec")
            if(DM_BUILD <= 1690)
                return list(\
                    "ptr_sd_pre_inc_call_arg(a, b) expected 22 got 401",\
                    "ao.n expected 22 got 21",\
                    "bo.n expected 400 got 401")
        if("pointers/safe/hop_colon_and_call")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 107",\
                    "local_b expected 200 got 77",\
                    "local_oo expected 77 got 40",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_bo expected 230 got 77")
            if(DM_BUILD >= 1668 && DM_BUILD <= 1689)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 107",\
                    "local_b expected 200 got 77",\
                    "local_oo expected 77 got 40",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_bo expected 230 got 77")
            if(DM_BUILD == 1690)
                return list(\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277")
            if(DM_BUILD == 1692)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 107",\
                    "local_b expected 200 got 77",\
                    "local_oo expected 77 got 40",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_bo expected 230 got 77")
        if("pointers/safe/hop_colon_and_call/call_deref")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77")
            if(DM_BUILD == 1690)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77")
        if("pointers/safe/hop_dot")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "Cannot read null.p")
            if(DM_BUILD >= 1668 && DM_BUILD <= 1689)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 107 got 30",\
                    "local_bo expected 230 got 307",\
                    "Cannot read null.p")
            if(DM_BUILD == 1690)
                return list(\
                    "local_o expected 107 got 30",\
                    "local_bo expected 230 got 307",\
                    "Cannot read null.p")
            if(DM_BUILD == 1692)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "local_o expected 107 got 30",\
                    "local_bo expected 230 got 307",\
                    "local_o expected 77 got 30",\
                    "local_bo expected 230 got 77",\
                    "caught expected 1 got 0",\
                    "local_bo expected 230 got 77")
        if("pointers/safe/hop_double_safe")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_o expected 77 got 0",\
                    "ptr_op_hop_safe_or(a, b) expected 55 got 77",\
                    "local_o expected 77 got 55",\
                    "ptr_op_hop_safe_and(a, b) expected 0 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "ptr_op_hop_safe_or(a, b) expected null got 77",\
                    "ptr_op_hop_safe_and(a, b) expected null got 77",\
                    "local_a expected 10 got 77")
            if(DM_BUILD >= 1668 && DM_BUILD <= 1672)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_o expected 77 got 0",\
                    "ptr_op_hop_safe_or(a, b) expected 55 got 77",\
                    "local_o expected 77 got 55",\
                    "ptr_op_hop_safe_and(a, b) expected 0 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "ptr_op_hop_safe_or(a, b) expected null got 77",\
                    "ptr_op_hop_safe_and(a, b) expected null got 77",\
                    "local_a expected 10 got 77")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_a expected 10 got 77")
            if(DM_BUILD == 1690)
                return list(\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_a expected 10 got 77")
            if(DM_BUILD == 1692)
                return list(\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77")
        if("pointers/safe/inc_deref")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list("bad pointer")
            if(DM_BUILD == 1690)
                return list(\
                    "y expected 123 got 10",\
                    "local_b expected 200 got 123",\
                    "bad pointer")
        if("pointers/safe/list_read_assign/call_deref")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "caught expected 1 got 0",\
                    "local_b expected 200 got 77")
        if("pointers/safe/list_updates")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1690)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "ptr_op_safe_list_val_add(a, b) expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "Cannot read null.L")
        if("pointers/safe/nested_read_assign")
            if(DM_BUILD <= 1667)
                return list(\
                    "ptr_op_nested_read(a) expected 10 got pointer.local_a",\
                    "ptr_op_nested_hop_read(a) expected 30 got pointer.local_o")
        if("pointers/safe/nested_read_assign/call_deref")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 77 got 10",\
                    "*ptr_a expected 77 got 10",\
                    "bad pointer")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "*ptr_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "*ptr_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "c1 expected 1 got 0",\
                    "local_b expected 200 got 77",\
                    "c2 expected 1 got 0",\
                    "local_b expected 200 got 77",\
                    "*ptr_b expected 200 got 77")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "*ptr_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "*ptr_b expected 200 got 77",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "c1 expected 1 got 0",\
                    "local_b expected 200 got 77",\
                    "c2 expected 1 got 0",\
                    "local_b expected 200 got 77",\
                    "*ptr_b expected 200 got 77")
        if("pointers/safe/nested_updates")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1690)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "ptr_op_nested_val_add(a, b) expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "Cannot read null.pp")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "ptr_op_nested_val_add(a, b) expected 87 got 277",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 77 got 19",\
                    "*ptr_a expected 77 got 19",\
                    "*(*ptr2_a) expected 77 got 19",\
                    "local_b expected 200 got 77",\
                    "*ptr_b expected 200 got 77",\
                    "*(*ptr2_b) expected 200 got 77")
        if("pointers/safe/src_and_del")
            if(DM_BUILD <= 1667)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "Cannot read null.p")
            if(DM_BUILD >= 1668 && DM_BUILD <= 1672)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277",\
                    "Cannot read null.p")
            if(DM_BUILD >= 1673 && DM_BUILD <= 1689)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277")
            if(DM_BUILD == 1690)
                return list(\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277")
            if(DM_BUILD == 1692)
                return list(\
                    "local_a expected 77 got 10",\
                    "local_b expected 200 got 77",\
                    "local_a expected 87 got 10",\
                    "local_b expected 200 got 277",\
                    "local_o expected 77 got 30",\
                    "local_b expected 200 got 77",\
                    "local_o expected 107 got 30",\
                    "local_b expected 200 got 277")
        if("savefile/alist/numeric")
            if(DM_BUILD < 1660)
                return list("list index out of bounds")
        if("savefile/alist/type")
            if(DM_BUILD >= 1648 && DM_BUILD < 1660)
                return list("istype(value, /alist) expected 1 got 0")
        if("savefile/default")
            if(DM_BUILD < 1674)
                return list("result.unchanged expected \"default\" got null")
        if("savefile/default/null_vs_missing")
            if(DM_BUILD < 1674)
                return list("result.unchanged expected \"default\" got null")
        if("savefile/dir/mutations")
            if(DM_BUILD >= 1674 && DM_BUILD < 1680)
                return list(\
                    "\"empty_dir\" in f.dir expected 1 got 0",\
                    "\"branch\" in f.dir expected 1 got 0",\
                    "\"branch\" in f.dir expected 1 got 0",\
                    "\"d2\" in f.dir expected 1 got 0")
        if("savefile/dir/remove_nonexistent")
            return list(\
                "f_null.dir.len expected 3 got 0",\
                "f_null\[\"hi\"] expected 6 got null",\
                "f_zero.dir.len expected 3 got 0",\
                "f_zero\[\"s\"] expected 53 got null",\
                "f_empty.dir.len expected 3 got 0",\
                "f_empty\[\"lol\"] expected \"LOL\" got null")
        if("savefile/directory")
            if(DM_BUILD >= 1674 && DM_BUILD < 1680)
                return list(\
                    "entries.Find(\"sample\") expected 1 got 0",\
                    "\"sample\" in entries expected 1 got 0")
        if("savefile/image/vars_roundtrip")
            if(DM_BUILD >= 1665 && DM_BUILD <= 1668)
                return list("read_err expected null got \"undefined variable /var/pixloc\"")
        if("spatial/grid/queries")
            if(DM_BUILD == 1645)
                return list(\
                    "get_dist(mover, target) expected 1 got 2",\
                    "step_away(mover, target, 1) expected 1 got 0")
        if("spatial/pixloc/fract")
            return list(\
                "istype(fr, /vector) expected 1 got 0",\
                "fr.x expected 0.75 got -30.25",\
                "fr.y expected 0.25 got -30.75")
        if("spatial/query/release_range")
            return list("refcount(subject) - base expected 0 got 1")
        if("spatial/query/release_subtract_loop")
            return list("refcount(subject) - base expected 0 got 1")
        if("spatial/query/release_view")
            return list("refcount(subject) - base expected 0 got 1")
        if("spatial/query/release_viewers")
            return list("refcount(subject) - base expected 0 got 1")
        if("spatial/vector/movement")
            if(DM_BUILD < 1650)
                return list(\
                    "o.dir expected 4 got 2",\
                    "o.dir expected 1 got 5")
        if("text/article/gender")
            if(DM_BUILD < 1674)
                return list("\"\\a \[thing]\" expected \"some things\" got \"a things\"")
        if("text/article/proper")
            if(DM_BUILD < 1674)
                return list(\
                    "\"\\a \[a]\" == \"thing\" expected 1 got 0",\
                    "\"\\a \[b]\" == \"a thing\" expected 1 got 0")
        if("text/article/proper_datum")
            if(DM_BUILD < 1674)
                return list("\"\\a \[item]\" == \"thing\" expected 1 got 0")
        if("text/convert/text2path_builtins")
            return list("text2path(s_list) expected /list got null")
        if("text/regex/case_unicode_alternation")
            if(DM_BUILD < 1642)
                return list("r.Find(\"keep TBH with ö\") expected 6 got 0")
        if("text/regex/catch_throw")
            if(DM_BUILD >= 1648)
                return list(\
                    "uncaught \"pw2_rx_err\"",\
                    "t_count expected 1 got 0",\
                    "t_caught expected \"pw2_rx_err\" got null",\
                    "pw_rx_log.Join(\",\") expected \"cb:ab,catch,done\" got \"cb:ab,after_replace,done\"")
        if("text/regex/global_find_start")
            return list("explicit_r.Find(\"aa bb\", 1) expected 1 got 4")
        if("text/regex/lookbehind")
            if(DM_BUILD < 1683)
                return list("pattern.Find_char(\"серп\") expected 0 got 2")
        if("text/regex/replace_char_state")
            return list(\
                "r.index expected 3 got 6",\
                "r.next expected 6 got 9")
        if("text/split/bounded_plain_end")
            return list(\
                "parts.len expected 2 got 3",\
                "parts\[2] expected \"c,d\" got \"c\"")
        if("text/unicode/ascii_far_past_end")
            return list("text2ascii_char(s, 99) expected 0 got 97")
        if("text/unicode/copy_char_reversed")
            return list("rev expected \"\" got \"\\ud83d\\ude00Z\"")
        if("text/unicode/span_char_offset")
            return list(\
                "spantext_char(\"é中abcd\", \"abcd\", 3) expected 4 got 2",\
                "nonspantext_char(\"é中abcd\", \"z\", 3) expected 4 got 2",\
                "spantext_char(\"abé中\", \"é中\", 3) expected 2 got 4",\
                "nonspantext_char(\"abé中\", \"z\", 3) expected 2 got 4",\
                "spantext_char(\"é中aÉb\", \"aÉb\", -3) expected 3 got 2",\
                "nonspantext_char(\"é中aÉb\", \"Z\", -3) expected 3 got 2")
        if("text/unicode/splice_reversed")
            return list(\
                "bad text or out of bounds",\
                "out expected \"a!def\" got null",\
                "splicetext_char(\"é中ab\", 4, 2, \"!\") expected \"\\u00e9!b\" got \"\\u00e9\\u4e2da!\"")
        if("text/utf8/regex_alternation")
            if(DM_BUILD < 1642)
                return list("folded.Replace(\"пРиВет.\", \"#\") expected \"#.\" got \"\\u043f\\u0420\\u0438\\u0412\\u0435\\u0442.\"")
        if("text/utf8/regex_case")
            if(DM_VERSION == 515 && DM_BUILD < 1642)
                return list(\
                    "folded.Find(sample) expected 2 got 5",\
                    "folded.Find_char(sample) expected 2 got 4",\
                    "text2ascii(folded.match) expected 201 got 233",\
                    "both.Replace(sample, \"X\") expected \"aXbXc\" got \"a\\u00c9bXc\"",\
                    "both.Replace_char(sample, \"X\") expected \"aXbXc\" got \"a\\u00c9bXc\"",\
                    "pair.Find(cyrillic) expected 1 got 0")
        if("text/utf8/split")
            if(DM_BUILD < 1670)
                return list(\
                    "parts.len expected 3 got 5",\
                    "parts\[1] expected \"\\u044f\" got \"\\u00d1\"",\
                    "parts\[2] expected \"\\u0451\" got \"\\u008f\"",\
                    "parts\[3] expected \"x\" got \"\\u00d1\"")
        if("time/clock/around_zero")
            if(DM_BUILD < 1668)
                return list(\
                    "t0 == \"00:00:00\" expected 1 got 0",\
                    "t1 == \"00:00:00\" expected 1 got 0",\
                    "tm1 == \"00:00:00\" expected 1 got 0")
        if("time/clock/calendar")
            if(world.system_type == "MS Windows" && (DM_BUILD in 1668 to 1669))
                return list(\
                    "clock_epoch(51458720, 0) expected \"2000-01-01\" got \"today\"",\
                    "clock_epoch(51804000, 2) expected \"2000-01-01\" got \"today\"",\
                    "clock_epoch(316224000, -2) expected \"2000-01-01\" got \"today\"",\
                    "clock_epoch(439476800, 0) expected \"2000-01-01\" got \"today\"")
        if("time/clock/date")
            if(DM_BUILD < 1643 || (world.system_type == "UNIX" && (DM_BUILD in 1668 to 1669)))
                return list("time2text(0, \"YYYY-MM-DD\", 0) == time2text(null, \"YYYY-MM-DD\", 0) expected 1 got 0")
        if("time/clock/negative_utc")
            if(DM_BUILD >= 1670 || world.system_type == "MS Windows")
                return list(\
                    "clock_epoch(-720000, 0) expected \"2000-01-01\" got \"today\"",\
                    "def_has_1999 expected 1 got 0")
        if("time/clock/realtime")
            if(world.system_type == "MS Windows" && (DM_BUILD in 1668 to 1669))
                return list(\
                    "abs(text2num(current) - text2num(year)) <= 1 expected 1 got 0",\
                    "clock_epoch(9468144 * 1000, 0) expected \"2000-01-01\" got \"today\"")
            if(DM_BUILD >= 1668 && DM_BUILD < 1670)
                return list("date expected \"2030-01-01\" got \"wrapped from today\"")
        if("time/clock/subsecond")
            if(DM_BUILD < 1668)
                return list(\
                    "time2text(1, \"hh:mm:ss\", 0) == \"00:00:00\" expected 1 got 0",\
                    "time2text(5, \"hh:mm:ss\", 0) == \"00:00:00\" expected 1 got 0",\
                    "time2text(9, \"hh:mm:ss\", 0) == \"00:00:00\" expected 1 got 0",\
                    "time2text(-1, \"hh:mm:ss\", 0) == \"00:00:00\" expected 1 got 0",\
                    "time2text(-5, \"hh:mm:ss\", 0) == \"00:00:00\" expected 1 got 0")
        if("time/clock/week_cutoff")
            if(world.system_type == "UNIX" && (DM_BUILD in 1668 to 1669))
                return list(\
                    "clock_epoch(863999, 0) expected \"today\" got \"2000-01-01\"",\
                    "clock_epoch(864000, 0) expected \"today\" got \"2000-01-01\"",\
                    "clock_epoch(864001, 0) expected \"today\" got \"2000-01-01\"",\
                    "clock_epoch(1000000, 0) expected \"today\" got \"2000-01-01\"",\
                    "clock_epoch(6047999, 0) expected \"today\" got \"2000-01-01\"",\
                    "clock_epoch(tod + (864000 - tod), 0) expected \"today\" got \"2000-01-01\"")
            if(world.system_type == "MS Windows" && (DM_BUILD in 1668 to 1669))
                return list(\
                    "clock_epoch(6048000, 0) expected \"2000-01-01\" got \"today\"",\
                    "clock_epoch(tod + (6048000 - tod), 0) expected \"2000-01-01\" got \"today\"")
        if("time/clock/zero")
            if(DM_BUILD < 1668)
                return list("time2text(0, \"hh:mm:ss\", 0) == \"00:00:00\" expected 1 got 0")
        if("types/atom/luminosity_gender")
            return list(\
                "m8.gender expected \"neuter\" got \"male\"",\
                "m16.gender expected \"neuter\" got \"female\"",\
                "m24.gender expected \"neuter\" got \"plural\"")
        if("types/disambiguate/proc_subtype")
            return list(\
                "!isnull(sub_path) expected 1 got 0",\
                "typesof(/datum/flatest_disambig_base/sub).len expected 2 got 1",\
                "!isnull(inst) expected 1 got 0",\
                "inst ? inst.opened : null expected 3 got null")
        if("types/final/typesof")
            return list(\
                "typesof(/datum/flatest_final_a).len expected 1 got 2",\
                "text2path(\"/datum/flatest_final_a/final\") expected null got /datum/flatest_final_a/final")
        if("types/image/membership")
            return list("i in o.contents expected 0 got 1")
        if("types/index")
            if(DM_BUILD < 1641)
                return list(\
                    "result expected null got 2",\
                    "rejected expected 1 got 0")
        if("types/new/invalid_argument")
            return list("missing_reported expected \"/obj/no_such_nt_type_2521435\" got \"Cannot create objects of type null.\"")
        if("types/parent/identity")
            if(DM_BUILD < 1641)
                return list(\
                    "mob_value.parent_type == /atom/movable expected 1 got 0",\
                    "area_value.parent_type == /atom expected 1 got 0",\
                    "list(/atom).Find(area_value.parent_type) expected 1 got 0")
        if("types/parent/identity_extra")
            if(DM_BUILD < 1641)
                return list(\
                    "lookup\[t.parent_type] expected null got \"atom_val\"",\
                    "im.parent_type == /datum expected 1 got 0",\
                    "lookup\[im.parent_type] expected \"datum_val\" got null")
        if("types/reference/tag_with_ref_suffix")
            return list(\
                "locate(suffixed) expected /datum/sample got /datum/sample",\
                "locate(suffixed) != a expected 1 got 0")
        if("vector/index_write")
            return list("cannot write to indexed value in this type of list")
        if("vector/iterate")
            return list(\
                "seen.len expected 3 got 0",\
                "seen.Join(\",\") expected \"7,8,9\" got \"\"")
        if("vector/text")
            if(DM_BUILD == 1648)
                return list("bad vector string")
        if("vector/turn")
            return list("copy.y expected 2 got -2", "v.y expected -2 got 2")
        if("vector/write_compound")
            if(DM_BUILD >= 1648 && DM_BUILD < 1665)
                return list(\
                    "bad vector size",\
                    "bad vector size")
        if("world/defaults")
            return list("world.sleep_offline expected 0 got 1")
        if("vector/write")
            if(DM_BUILD >= 1648 && DM_BUILD < 1665)
                return list("bad vector size")
    return null

/proc/repeated_failure(message, count)
    var/list/errors = list()
    for(var/i = 1 to count)
        errors += message
    return errors
