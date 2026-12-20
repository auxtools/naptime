var/fld_rhs_calls = 0
var/fld_recv_calls = 0
var/fld_trace = ""
var/fld_gval = 300
var/obj/fld_item/fld_gitem

/obj/fld_item
    name = "item_def"
    desc = "desc_def"
    icon_state = "ic_def"
    var/ax = ""
    var/ay = ""
    var/val = ""
    var/status = ""
    var/obj/fld_item/ao
    var/obj/fld_item/proto
    var/list/l

/obj/fld_item/proc/fld_g() as /obj/fld_item
    fld_recv_calls++
    return ao ? ao : src

/obj/fld_item/proc/fld_get_val()
    fld_rhs_calls++
    return val

/obj/fld_item/proc/fld_m_imp_name_or_held(obj/fld_item/b)
    name = ""
    name ||= b.val

/obj/fld_item/proc/fld_m_exp_name_or_held(obj/fld_item/b)
    src.name = ""
    src.name ||= b.val

/obj/fld_item/proc/fld_m_imp_name_and_held(obj/fld_item/b)
    name = "init"
    name &&= b.val

/obj/fld_item/proc/fld_m_exp_name_and_held(obj/fld_item/b)
    src.name = "init"
    src.name &&= b.val

/obj/fld_item/proc/fld_m_bare_tag_after_ax(obj/fld_item/b)
    ax = "set"
    tag ||= b.val

/obj/fld_item/proc/fld_m_bare_tag_after_src_ax(obj/fld_item/b)
    src.ax = "set"
    tag ||= b.val

/obj/fld_item/proc/fld_m_src_ax_or_src_ic()
    return (src.ax ||= src.icon_state)

/obj/fld_item/proc/fld_m_ax_or_ic()
    return (ax ||= icon_state)

/obj/fld_item/proc/fld_m_src_ax_or_ic()
    return (src.ax ||= icon_state)

/obj/fld_item/proc/fld_m_src_ax_or_other_ic(obj/fld_item/b)
    return (src.ax ||= b.icon_state)

/obj/fld_item/proc/fld_m_ic_or_initial()
    return (icon_state ||= initial(proto.icon_state))

/datum/fld_box
    var/id = "anon"
    var/x
    var/y = 11
    var/z = 99
    var/w = 131
    var/n = 0
    var/len = 99
    var/a = 55
    var/datum/fld_box/b
    var/datum/fld_box/c
    var/obj/fld_item/ao
    var/datum/fld_box/ret

/datum/fld_box/New(new_id = "anon", init_x = null, init_y = 11, init_z = 99, init_w = 131)
    id = new_id
    x = init_x
    y = init_y
    z = init_z
    w = init_w

/datum/fld_box/proc/fld_get_y()
    fld_rhs_calls++
    return y

/datum/fld_box/proc/fld_take(arg) as /datum/fld_box
    fld_tr("tk:[id]([isnull(arg) ? "null" : arg])")
    return ret ? ret : src

/datum/fld_box/proc/fld_take2(a1, a2) as /datum/fld_box
    fld_tr("tk2:[id]([isnull(a1) ? "null" : a1],[isnull(a2) ? "null" : a2])")
    return ret ? ret : src

/datum/fld_box/proc/fld_m_imp_or_stmt()
    x ||= y

/datum/fld_box/proc/fld_m_imp_and_stmt()
    x &&= y

/datum/fld_box/proc/fld_m_imp_or_val()
    return (x ||= y)

/datum/fld_box/proc/fld_m_imp_and_val()
    return (x &&= y)

/datum/fld_box/proc/fld_m_exp_or_stmt()
    src.x ||= src.y

/datum/fld_box/proc/fld_m_exp_and_stmt()
    src.x &&= src.y

/datum/fld_box/proc/fld_m_exp_or_val()
    return (src.x ||= src.y)

/datum/fld_box/proc/fld_m_exp_and_val()
    return (src.x &&= src.y)

/datum/fld_box/proc/fld_m_mix_exp_imp_or()
    return (src.x ||= y)

/datum/fld_box/proc/fld_m_mix_imp_exp_or()
    return (x ||= src.y)

/datum/fld_box/proc/fld_m_mix_exp_imp_and()
    return (src.x &&= y)

/datum/fld_box/proc/fld_m_mix_imp_exp_and()
    return (x &&= src.y)

/datum/fld_box/proc/fld_m_imp_or_dirty(datum/fld_box/other)
    var/t = other.z
    x ||= y
    return t ? x : x

/datum/fld_box/proc/fld_m_exp_or_dirty(datum/fld_box/other)
    var/t = other.z
    src.x ||= src.y
    return t ? src.x : src.x

/datum/fld_box/proc/fld_m_imp_and_dirty(datum/fld_box/other)
    var/t = other.z
    x &&= y
    return t ? x : x

/datum/fld_box/proc/fld_m_exp_and_dirty(datum/fld_box/other)
    var/t = other.z
    src.x &&= src.y
    return t ? src.x : src.x

/datum/fld_box/proc/fld_m_imp_or_held_src()
    src.z = 77
    return (x ||= y)

/datum/fld_box/proc/fld_m_exp_and_held_bare()
    z = 77
    return (src.x &&= src.y)

/datum/fld_box/proc/fld_m_imp_or_call_arg()
    return (x ||= fld_bump(y))

/datum/fld_box/proc/fld_m_imp_or_method()
    return (x ||= fld_get_y())

/datum/fld_box/proc/fld_m_imp_or_embed()
    return (x ||= "v=[y]")

/datum/fld_box/proc/fld_m_safe_src_or_exp()
    return (src?.x ||= src.y)

/datum/fld_box/proc/fld_m_safe_src_or_imp()
    return (src?.x ||= y)

/datum/fld_box/proc/fld_m_safe_src_b_or()
    return (src?.b.x ||= y)

/datum/fld_box/proc/fld_m_src_b_or_src_by_dirty(datum/fld_box/other)
    var/t = other.z
    var/r = (src.b.x ||= src.b.y)
    return t ? r : r

/datum/fld_box/proc/fld_m_src_b_or_bare_y_dirty(datum/fld_box/other)
    var/t = other.z
    var/r = (src.b.x ||= y)
    return t ? r : r

/datum/fld_box/proc/fld_m_bare_b_or_bare_by_dirty(datum/fld_box/other)
    var/t = other.z
    var/r = (b.x ||= b.y)
    return t ? r : r

/datum/fld_box/proc/fld_m_bare_b_or_bare_y_dirty(datum/fld_box/other)
    var/t = other.z
    var/r = (b.x ||= y)
    return t ? r : r

/datum/fld_box/proc/fld_m_bare_b_and_src_y_dirty(datum/fld_box/other)
    var/t = other.z
    var/r = (b.x &&= src.y)
    return t ? r : r

/datum/fld_box/proc/fld_m_imp_or_adj_z(datum/fld_box/rhs, datum/fld_box/other)
    var/t = other.z
    x ||= rhs.y
    var/sz = z
    return t ? sz : sz

/datum/fld_box/proc/fld_m_exp_or_adj_z(datum/fld_box/rhs, datum/fld_box/other)
    var/t = other.z
    src.x ||= rhs.y
    var/sz = src.z
    return t ? sz : sz

/datum/fld_box/proc/fld_m_imp_and_adj_z(datum/fld_box/rhs, datum/fld_box/other)
    var/t = other.z
    x &&= rhs.y
    var/sz = z
    return t ? sz : sz

/datum/fld_box/proc/fld_m_unary_src()
    var/old_x = x++
    var/new_y = ++src.y
    return old_x * 100 + new_y

/datum/fld_named
    var/name = ""
    var/x = ""

/datum/fld_bare
    var/x = ""

/proc/fld_reset()
    fld_rhs_calls = 0
    fld_recv_calls = 0
    fld_trace = ""

/proc/fld_tr(msg)
    if(fld_trace != "")
        fld_trace += ";"
    fld_trace += msg

/proc/fld_bump(val, tag = null)
    fld_rhs_calls++
    if(!isnull(tag))
        fld_tr("rhs:[tag]")
    return val

/proc/fld_clobber_call(datum/fld_box/other, val)
    fld_rhs_calls++
    var/t = other.z
    return val + (t ? 0 : 0)

/proc/fld_mix2(v1, v2)
    fld_tr("m2([v1],[v2])")
    return v1 + v2

/proc/fld_get_item(obj/fld_item/p) as /obj/fld_item
    fld_recv_calls++
    return p

/proc/fld_mk_item(nm, ds, axv, vv, ic = "ic_def", stv = "P_S")
    var/obj/fld_item/o = new()
    o.name = nm
    o.desc = ds
    o.ax = axv
    o.val = vv
    o.icon_state = ic
    o.status = stv
    return o

/proc/fld_mk_chain(a_x, ab_x, abc_x)
    var/datum/fld_box/a = new("A", a_x, 111, 121, 131)
    var/datum/fld_box/ab = new("AB", ab_x, 211, 221, 231)
    var/datum/fld_box/abc = new("ABC", abc_x, 311, 321, 331)
    a.b = ab
    ab.c = abc
    return a

/proc/fld_mk_safe_pair(a_x, ab_x)
    var/datum/fld_box/a = new("A", a_x, 111, 121, 131)
    var/datum/fld_box/ab = new("AB", ab_x, 211, 221, 231)
    var/datum/fld_box/can = new("CAN", 901, 911, 921, 931)
    a.b = ab
    ab.b = can
    return a

/proc/fld_op_name_or_held(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.val

/proc/fld_op_name_and_held(obj/fld_item/p, obj/fld_item/b)
    p.name = "p_set"
    p.name &&= b.val

/proc/fld_op_name_or_held_bare(obj/fld_item/p, datum/fld_bare/d)
    p.name = ""
    p.name ||= d.x

/proc/fld_op_name_and_held_bare(obj/fld_item/p, datum/fld_bare/d)
    p.name = "p_set"
    p.name &&= d.x

/proc/fld_op_name_or_fresh(obj/fld_item/p, obj/fld_item/b)
    p.name ||= b.val

/proc/fld_op_name_or_fresh_bare(obj/fld_item/p, datum/fld_bare/d)
    p.name ||= d.x

/proc/fld_op_name_and_fresh(obj/fld_item/p, obj/fld_item/b)
    p.name &&= b.val

/proc/fld_op_name_or_short(obj/fld_item/p, obj/fld_item/b)
    p.name = "keep"
    p.name ||= b.val

/proc/fld_op_name_and_short(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name &&= b.val

/proc/fld_op_name_or_dirty_other(obj/fld_item/p, obj/fld_item/b, obj/fld_item/o)
    var/t = o.ax
    p.name ||= b.val
    return t

/proc/fld_op_name_or_dirty_rhs(obj/fld_item/p, obj/fld_item/b)
    var/t = b.val
    p.name ||= b.val
    return t

/proc/fld_op_name_or_held_desc(obj/fld_item/p, obj/fld_item/b)
    var/t = p.desc
    p.name ||= b.val
    return t

/proc/fld_op_name_or_held_ax(obj/fld_item/p, obj/fld_item/b)
    var/t = p.ax
    p.name ||= b.val
    return t

/proc/fld_op_name_or_held_same(obj/fld_item/p, obj/fld_item/b)
    var/t = p.name
    p.name ||= b.val
    return t

/proc/fld_op_name_or_val_held(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    return (p.name ||= b.val)

/proc/fld_op_name_or_val_fresh(obj/fld_item/p, obj/fld_item/b)
    return (p.name ||= b.val)

/proc/fld_op_name_or_val_expr(obj/fld_item/p, obj/fld_item/b)
    return p.ax + (p.name ||= b.val)

/proc/fld_op_name_and_val_held(obj/fld_item/p, obj/fld_item/b)
    p.name = "init"
    return (p.name &&= b.val)

/proc/fld_op_name_and_val_fresh(obj/fld_item/p, obj/fld_item/b)
    return (p.name &&= b.val)

/proc/fld_op_name_if_or(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    if(p.name ||= b.val)
        return "T:[p.desc]"
    return "F:[p.desc]"

/proc/fld_op_name_if_and(obj/fld_item/p, obj/fld_item/b)
    p.name = "init"
    if(p.name &&= b.val)
        return "T:[p.desc]"
    return "F:[p.desc]"

/proc/fld_op_desc_or_fresh(atom/p, obj/fld_item/b)
    p.desc ||= b.val

/proc/fld_op_desc_or_held(atom/p, obj/fld_item/b)
    p.desc = ""
    p.desc ||= b.val

/proc/fld_op_desc_and_held(atom/p, obj/fld_item/b)
    p.desc = "init"
    p.desc &&= b.val

/proc/fld_op_ax_or_fresh(obj/fld_item/p, obj/fld_item/b)
    p.ax ||= b.val

/proc/fld_op_ax_or_held(obj/fld_item/p, obj/fld_item/b)
    p.ax = ""
    p.ax ||= b.val

/proc/fld_op_ax_and_held(obj/fld_item/p, obj/fld_item/b)
    p.ax = "init"
    p.ax &&= b.val

/proc/fld_op_ax_after_name(obj/fld_item/p, obj/fld_item/b)
    var/t = p.name
    p.ax ||= b.val
    return t

/proc/fld_op_custom_datum_name_held(datum/fld_named/p, datum/fld_named/b)
    p.name = ""
    p.name ||= b.x

/proc/fld_op_tag_or_fresh(datum/fld_box/p, datum/fld_box/b)
    p.tag ||= b.x

/proc/fld_op_tag_or_held(datum/fld_box/p, datum/fld_box/b)
    p.tag = null
    p.tag ||= b.x

/proc/fld_op_tag_and_held(datum/fld_box/p, datum/fld_box/b)
    p.tag = "fld_ti_and"
    p.tag &&= b.x

/proc/fld_op_tag_or_val(datum/fld_box/p, datum/fld_box/b)
    p.tag = null
    return (p.tag ||= b.x)

/proc/fld_op_tag_and_val(datum/fld_box/p, datum/fld_box/b)
    p.tag = "fld_ti_val"
    return (p.tag &&= b.x)

/proc/fld_op_list_len_or_held(list/l, datum/fld_box/b)
    l.len = 0
    l.len ||= b.n

/proc/fld_op_list_len_and_held(list/l, datum/fld_box/b)
    l.len = 2
    l.len &&= b.n

/proc/fld_op_matrix_a_or_held(matrix/m, datum/fld_box/b)
    m.a = 0
    m.a ||= b.n

/proc/fld_op_world_name_or_fresh(obj/fld_item/b)
    world.name ||= b.val

/proc/fld_op_world_name_or_bare(datum/fld_bare/d)
    world.name ||= d.x

/proc/fld_op_world_name_or_held(obj/fld_item/b)
    world.name = ""
    world.name ||= b.val

/proc/fld_op_world_name_or_short(obj/fld_item/b)
    world.name = "wn_keep"
    world.name ||= b.val

/proc/fld_op_world_name_or_dirty(obj/fld_item/b)
    var/t = b.val
    world.name ||= b.val
    return t

/proc/fld_op_world_name_or_val(obj/fld_item/b)
    world.name = ""
    return (world.name ||= b.val)

/proc/fld_op_world_name_and_held(obj/fld_item/b)
    world.name = "wn_init"
    world.name &&= b.val

/proc/fld_op_world_name_and_val(obj/fld_item/b)
    world.name = "wn_init"
    return (world.name &&= b.val)

/proc/fld_op_world_name_or_call()
    world.name = ""
    world.name ||= fld_bump("wn_call")

/proc/fld_op_world_name_or_list(list/l)
    world.name = ""
    world.name ||= l[1]

/proc/fld_op_world_name_or_chain(obj/fld_item/b)
    world.name = ""
    world.name ||= b.ao.val

/proc/fld_op_world_status_held_name(obj/fld_item/b)
    var/t = world.name
    world.status ||= b.val
    return t

/proc/fld_op_world_name_followup_status(obj/fld_item/b)
    world.name = ""
    world.name ||= b.val
    return world.status

/proc/fld_op_world_safe_or_fresh(obj/fld_item/b)
    world?.name ||= b.val

/proc/fld_op_world_safe_or_held(obj/fld_item/b)
    world.name = ""
    world?.name ||= b.val

/proc/fld_op_name_rhs_lit(obj/fld_item/p)
    p.name = ""
    p.name ||= "lit_rhs"

/proc/fld_op_name_rhs_self_desc(obj/fld_item/p)
    p.name = ""
    p.name ||= p.desc

/proc/fld_op_name_rhs_own_chain(obj/fld_item/p)
    var/t = p.ax
    p.name ||= p.ao.val
    return t

/proc/fld_op_name_rhs_other_chain(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.ao.val

/proc/fld_op_name_rhs_safe_field(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b?.val

/proc/fld_op_name_rhs_list(obj/fld_item/p, list/l)
    p.name = ""
    p.name ||= l[1]

/proc/fld_op_name_rhs_field_list(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.l[1]

/proc/fld_op_name_rhs_method(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.fld_get_val()

/proc/fld_op_name_rhs_global_call(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= fld_bump(b.val)

/proc/fld_op_name_rhs_embed(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= "e:[b.val]"

/proc/fld_op_name_rhs_ternary(obj/fld_item/p, obj/fld_item/b)
    var/t = p.ax
    p.name ||= (b ? b.val : "fb")
    return t

/proc/fld_op_tag_rhs_own_chain(datum/fld_box/d)
    var/t = d.x
    d.tag ||= d.b.x
    return t

/proc/fld_op_tag_rhs_ternary(datum/fld_box/d, datum/fld_box/b)
    var/t = d.x
    d.tag ||= (b ? b.x : "fld_fb")
    return t

/proc/fld_op_call_method_name_or(obj/fld_item/p, obj/fld_item/b)
    p.fld_g().name ||= b.val

/proc/fld_op_call_method_name_val(obj/fld_item/p, obj/fld_item/b)
    return (p.fld_g().name ||= b.val)

/proc/fld_op_call_global_name_or(obj/fld_item/p, obj/fld_item/b)
    fld_get_item(p).name ||= b.val

/proc/fld_op_call_null_safe_name(obj/fld_item/b)
    return (fld_get_item(null)?.name ||= b.fld_get_val())

/proc/fld_op_gitem_name_or_fresh(obj/fld_item/b)
    fld_gitem.name ||= b.val

/proc/fld_op_gitem_name_or_held(obj/fld_item/b)
    fld_gitem.name = ""
    fld_gitem.name ||= b.val

/proc/fld_op_gitem_ax_or_held(obj/fld_item/b)
    fld_gitem.ax = ""
    fld_gitem.ax ||= b.val

/proc/fld_op_alias_atom_name(datum/p, obj/fld_item/b)
    var/atom/q = p
    q.name = ""
    q.name ||= b.val

/proc/fld_op_alias_datum_tag(datum/fld_box/p, datum/fld_box/b)
    var/datum/fld_box/q = p
    q.tag = null
    q.tag ||= b.x

/proc/fld_op_followup_name_fresh_desc(atom/p, obj/fld_item/b)
    p.name ||= b.val
    return p.desc

/proc/fld_op_followup_name_held_desc(atom/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.val
    return p.desc

/proc/fld_op_followup_name_held_ax(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.val
    return p.ax

/proc/fld_op_followup_name_and_desc(atom/p, obj/fld_item/b)
    p.name = "init"
    p.name &&= b.val
    return p.desc

/proc/fld_op_followup_name_write_desc(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p.name ||= b.val
    p.desc = "written_after"

/proc/fld_op_followup_held_desc_field(atom/p, obj/fld_item/b)
    var/t = p.desc
    p.name ||= b.val
    return "[p.desc]|[t]"

/proc/fld_op_followup_tag_or_x(datum/fld_box/p, datum/fld_box/b)
    p.tag = null
    p.tag ||= b.x
    return p.x

/proc/fld_op_followup_tag_short_x(datum/fld_box/p, datum/fld_box/b)
    p.tag = "fld_tf_keep"
    p.tag ||= b.x
    return p.x

/proc/fld_op_followup_tag_and_x(datum/fld_box/p, datum/fld_box/b)
    p.tag = "fld_tf_init"
    p.tag &&= b.x
    return p.x

/proc/fld_op_followup_chain_desc(datum/fld_box/a, obj/fld_item/b)
    a.ao.name = ""
    a.ao.name ||= b.val
    return a.ao.desc

/proc/fld_op_followup_safe_desc(atom/p, obj/fld_item/b)
    p.name = ""
    p?.name ||= b.val
    return p.desc

/proc/fld_op_safe_name_or_fresh(obj/fld_item/p, obj/fld_item/b)
    p?.name ||= b.val

/proc/fld_op_safe_name_or_held(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    p?.name ||= b.val

/proc/fld_op_safe_name_and_fresh(obj/fld_item/p, obj/fld_item/b)
    p?.name &&= b.val

/proc/fld_op_safe_name_and_held(obj/fld_item/p, obj/fld_item/b)
    p.name = "init"
    p?.name &&= b.val

/proc/fld_op_safe_name_or_val(obj/fld_item/p, obj/fld_item/b)
    return (p?.name ||= b.val)

/proc/fld_op_safe_name_or_val_held(obj/fld_item/p, obj/fld_item/b)
    p.name = ""
    return (p?.name ||= b.val)

/proc/fld_op_safe_name_and_val(obj/fld_item/p, obj/fld_item/b)
    return (p?.name &&= b.val)

/proc/fld_op_safe_name_or_call(obj/fld_item/p, obj/fld_item/b)
    return (p?.name ||= b.fld_get_val())

/proc/fld_op_safe_name_and_call(obj/fld_item/p, obj/fld_item/b)
    return (p?.name &&= b.fld_get_val())

/proc/fld_op_safe_chain_name_or(obj/fld_item/p, obj/fld_item/b)
    p?.ao.name ||= b.val

/proc/fld_op_safe_dbl_name_or(obj/fld_item/p, obj/fld_item/b)
    return (p?.ao?.name ||= b.val)

/proc/fld_op_same_or_stmt_fresh(datum/fld_box/a)
    a.x ||= a.y

/proc/fld_op_same_or_stmt_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    a.x ||= a.y
    return t

/proc/fld_op_same_and_stmt_fresh(datum/fld_box/a)
    a.x &&= a.y

/proc/fld_op_same_and_stmt_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    a.x &&= a.y
    return t

/proc/fld_op_same_or_val_fresh(datum/fld_box/a)
    return (a.x ||= a.y)

/proc/fld_op_same_or_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x ||= a.y)
    return t ? r : r

/proc/fld_op_same_and_val_fresh(datum/fld_box/a)
    return (a.x &&= a.y)

/proc/fld_op_same_and_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x &&= a.y)
    return t ? r : r

/proc/fld_op_same_or_call_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x ||= a.fld_get_y())
    return t ? r : r

/proc/fld_op_same_or_arg_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x ||= fld_bump(a.y))
    return t ? r : r

/proc/fld_op_same_or_embed_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x ||= "e=[a.y]")
    return t ? r : r

/proc/fld_op_same_or_intervening(datum/fld_box/a, datum/fld_box/b)
    return (a.x ||= b.y + a.y)

/proc/fld_op_diff_or_stmt(datum/fld_box/a, datum/fld_box/b)
    a.x ||= b.y

/proc/fld_op_diff_and_stmt(datum/fld_box/a, datum/fld_box/b)
    a.x &&= b.y

/proc/fld_op_diff_or_val(datum/fld_box/a, datum/fld_box/b)
    return (a.x ||= b.y)

/proc/fld_op_diff_and_val(datum/fld_box/a, datum/fld_box/b)
    return (a.x &&= b.y)

/proc/fld_op_colon_untyped_name_held(p, obj/fld_item/b)
    p:name = ""
    p:name ||= b.val

/proc/fld_op_colon_typed_name_held(obj/fld_item/p, obj/fld_item/b)
    p:name = ""
    p:name ||= b.val

/proc/fld_op_colon_typed_ax_held(obj/fld_item/p, obj/fld_item/b)
    p:ax = ""
    p:ax ||= b.val

/proc/fld_op_untyped_same_or_fresh(u)
    return (u:x ||= u:y)

/proc/fld_op_untyped_same_or_dirty(u, datum/fld_box/other)
    var/t = other.z
    var/r = (u:x ||= u:y)
    return t ? r : r

/proc/fld_op_untyped_same_and_dirty(u, datum/fld_box/other)
    var/t = other.z
    var/r = (u:x &&= u:y)
    return t ? r : r

/proc/fld_op_untyped_diff_or(u, v)
    return (u:x ||= v:y)

/proc/fld_op_untyped_ab_or_aby_dirty(u, datum/fld_box/other)
    var/t = other.z
    var/r = (u:b:x ||= u:b:y)
    return t ? r : r

/proc/fld_op_untyped_ab_or_ay_dirty(u, datum/fld_box/other)
    var/t = other.z
    var/r = (u:b:x ||= u:y)
    return t ? r : r

/proc/fld_op_safe_colon_or_val(u, datum/fld_box/b)
    return (u?:x ||= b.y)

/proc/fld_op_safe_colon_and_val(u, datum/fld_box/b)
    return (u?:x &&= b.y)

/proc/fld_op_safe_colon_multi_or(u, datum/fld_box/b)
    return (u?:b.x ||= b.y)

/proc/fld_op_safe_colon_dbl_and(u, datum/fld_box/b)
    return (u?:b?:x &&= b.y)

/proc/fld_op_ab_or_aby_stmt_fresh(datum/fld_box/a)
    a.b.x ||= a.b.y

/proc/fld_op_ab_or_aby_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x ||= a.b.y)
    return t ? r : r

/proc/fld_op_ab_or_aby_dirty_d2(datum/fld_box/a, datum/fld_box/other)
    var/t = other.b.z
    var/r = (a.b.x ||= a.b.y)
    return t ? r : r

/proc/fld_op_ab_or_aby_prewarm_a(datum/fld_box/a)
    var/t = a.z
    var/r = (a.b.x ||= a.b.y)
    return t ? r : r

/proc/fld_op_ab_or_aby_prewarm_ab(datum/fld_box/a)
    var/t = a.b.z
    var/r = (a.b.x ||= a.b.y)
    return t ? r : r

/proc/fld_op_ab_and_aby_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x &&= a.b.y)
    return t ? r : r

/proc/fld_op_ab_or_ay_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x ||= a.y)
    return t ? r : r

/proc/fld_op_ab_and_ay_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x &&= a.y)
    return t ? r : r

/proc/fld_op_ab_or_by_val_dirty(datum/fld_box/a, datum/fld_box/b, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x ||= b.y)
    return t ? r : r

/proc/fld_op_ab_and_by_val_dirty(datum/fld_box/a, datum/fld_box/b, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x &&= b.y)
    return t ? r : r

/proc/fld_op_ab_or_ay_or_by_dirty(datum/fld_box/a, datum/fld_box/b, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x ||= (a.y || b.y))
    return t ? r : r

/proc/fld_op_a_or_aby_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x ||= a.b.y)
    return t ? r : r

/proc/fld_op_a_and_aby_val_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x &&= a.b.y)
    return t ? r : r

/proc/fld_op_abc_or_abcy_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.b.z
    var/r = (a.b.c.x ||= a.b.c.y)
    return t ? r : r

/proc/fld_op_abc_or_aby_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.b.z
    var/r = (a.b.c.x ||= a.b.y)
    return t ? r : r

/proc/fld_op_abc_or_ay_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.b.z
    var/r = (a.b.c.x ||= a.y)
    return t ? r : r

/proc/fld_op_ab_or_abcy_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.b.z
    var/r = (a.b.x ||= a.b.c.y)
    return t ? r : r

/proc/fld_op_abc_and_aby_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.b.z
    var/r = (a.b.c.x &&= a.b.y)
    return t ? r : r

/proc/fld_op_ab_mix_ay_aby_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x ||= a.y + a.b.y)
    return t ? r : r

/proc/fld_op_ab_mix_aby_ay_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.b.x ||= a.b.y + a.y)
    return t ? r : r

/proc/fld_op_chain_ao_name_or_fresh(datum/fld_box/a, obj/fld_item/b)
    a.ao.name ||= b.val

/proc/fld_op_chain_ao_name_or_held(datum/fld_box/a, obj/fld_item/b)
    a.ao.name = ""
    a.ao.name ||= b.val

/proc/fld_op_chain_ao_name_or_read(datum/fld_box/a, obj/fld_item/b)
    var/t = a.ao.name
    a.ao.name ||= b.val
    return t

/proc/fld_op_chain_ao_name_and_held(datum/fld_box/a, obj/fld_item/b)
    a.ao.name = "init"
    a.ao.name &&= b.val

/proc/fld_op_chain_obj_ao_name_held(obj/fld_item/p, obj/fld_item/b)
    p.ao.name = ""
    p.ao.name ||= b.val

/proc/fld_op_chain_b_tag_or(datum/fld_box/a, datum/fld_box/b)
    a.b.tag ||= b.x

/proc/fld_op_safe_same_or_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a?.x ||= a.y)
    return t ? r : r

/proc/fld_op_safe_same_safe_rhs_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a?.x ||= a?.y)
    return t ? r : r

/proc/fld_op_safe_same_and_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a?.x &&= a.y)
    return t ? r : r

/proc/fld_op_safe_diff_or_call(datum/fld_box/a, v)
    return (a?.x ||= fld_bump(v))

/proc/fld_op_safe_diff_and_call(datum/fld_box/a, v)
    return (a?.x &&= fld_bump(v))

/proc/fld_op_safe_multi_or_stmt(datum/fld_box/a, datum/fld_box/b)
    a?.b.x ||= b.y

/proc/fld_op_safe_multi_or_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.b.x ||= b.y)

/proc/fld_op_safe_multi_and_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.b.x &&= b.y)

/proc/fld_op_safe_dbl_or_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.b?.x ||= b.y)

/proc/fld_op_safe_depth3_or_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.b.c.x ||= b.y)

/proc/fld_op_safe_multi_branch_ternary(datum/fld_box/a, flag, datum/fld_box/x, datum/fld_box/y)
    return (a?.b.x ||= (flag ? x.y : y.y))

/proc/fld_op_safe_multi_branch_or(datum/fld_box/a, datum/fld_box/x, datum/fld_box/y)
    return (a?.b.x &&= (x.y || y.y))

/proc/fld_op_safe_multi_branch_safe(datum/fld_box/a, datum/fld_box/x)
    return (a?.b.x ||= x?.y)

/proc/fld_op_safe_adj_read_a(datum/fld_box/a, datum/fld_box/b)
    a?.x ||= b.y
    return a?.z

/proc/fld_op_safe_adj_read_b(datum/fld_box/a, datum/fld_box/b)
    a?.x ||= b.y
    return b.z

/proc/fld_op_safe_ab_adj_read_ab(datum/fld_box/a, datum/fld_box/b)
    a?.b.x ||= b.y
    return a?.b.z

/proc/fld_op_safe_ab_ay_adj_read_a(datum/fld_box/a)
    a?.b.x ||= a.y
    return a?.z

/proc/fld_op_call_arg_same(datum/fld_box/outer, datum/fld_box/a)
    return outer.fld_take(a.x ||= a.y)

/proc/fld_op_call_arg_diff_dirty(datum/fld_box/outer, datum/fld_box/a, datum/fld_box/b, datum/fld_box/other)
    var/t = other.z
    var/r = outer.fld_take(a.x ||= b.y)
    return t ? r : r

/proc/fld_op_call_arg_and_diff(datum/fld_box/outer, datum/fld_box/a, datum/fld_box/b)
    return outer.fld_take(a.x &&= b.y)

/proc/fld_op_call_arg_two(datum/fld_box/outer, datum/fld_box/a, datum/fld_box/b)
    return outer.fld_take2(a.x ||= b.y, outer.z)

/proc/fld_op_safe_call_arg_or(datum/fld_box/outer, datum/fld_box/a, datum/fld_box/b)
    return outer?.fld_take(a.x ||= b.y)

/proc/fld_op_safe_ab_call_arg_or(datum/fld_box/a, datum/fld_box/c)
    return a?.b.fld_take(c.x ||= a.y)

/proc/fld_op_adj_same_or_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    a.x ||= a.y
    var/az = a.z
    return t ? az : az

/proc/fld_op_adj_same_and_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    a.x &&= a.y
    var/az = a.z
    return t ? az : az

/proc/fld_op_adj_diff_or_a(datum/fld_box/a, datum/fld_box/b)
    a.x ||= b.y
    return a.z

/proc/fld_op_adj_diff_or_b(datum/fld_box/a, datum/fld_box/b)
    a.x ||= b.y
    return b.z

/proc/fld_op_adj_diff_and_a(datum/fld_box/a, datum/fld_box/b)
    a.x &&= b.y
    return a.z

/proc/fld_op_adj_ab_by_ab(datum/fld_box/a, datum/fld_box/b)
    a.b.x ||= b.y
    return a.b.z

/proc/fld_op_adj_ab_by_a(datum/fld_box/a, datum/fld_box/b)
    a.b.x ||= b.y
    return a.z

/proc/fld_op_adj_ab_by_b(datum/fld_box/a, datum/fld_box/b)
    a.b.x ||= b.y
    return b.z

/proc/fld_op_expr_or_plus_az(datum/fld_box/a, datum/fld_box/b)
    return (a.x ||= b.y) + a.z

/proc/fld_op_expr_or_plus_bz(datum/fld_box/a, datum/fld_box/b)
    return (a.x ||= b.y) + b.z

/proc/fld_op_expr_and_plus_az(datum/fld_box/a, datum/fld_box/b)
    return (a.x &&= b.y) + a.z

/proc/fld_op_expr_ab_ay_plus_abz(datum/fld_box/a)
    return (a.b.x ||= a.y) + a.b.z

/proc/fld_op_expr_ab_aby_plus_az(datum/fld_box/a)
    return (a.b.x ||= a.b.y) + a.z

/proc/fld_op_adj_write_aw(datum/fld_box/a, datum/fld_box/b)
    a.x ||= b.y
    a.w = 501

/proc/fld_op_adj_ab_write_abw(datum/fld_box/a, datum/fld_box/b)
    a.b.x ||= b.y
    a.b.w = 502

/proc/fld_op_if_or_read_az(datum/fld_box/a, datum/fld_box/b)
    if(a.x ||= b.y)
        return a.z
    return -a.z

/proc/fld_op_if_and_read_az(datum/fld_box/a, datum/fld_box/b)
    if(a.x &&= b.y)
        return a.z
    return -a.z

/proc/fld_op_sc_or_stmt(datum/fld_box/a, v)
    a.x ||= fld_bump(v)

/proc/fld_op_sc_or_val(datum/fld_box/a, v)
    return (a.x ||= fld_bump(v))

/proc/fld_op_sc_and_stmt(datum/fld_box/a, v)
    a.x &&= fld_bump(v)

/proc/fld_op_sc_and_val(datum/fld_box/a, v)
    return (a.x &&= fld_bump(v))

/proc/fld_op_folded_rhs_or(datum/fld_box/a, flag, list/l)
    return (a.x ||= (flag ? (null ? l.len : 2) : 3))

/proc/fld_op_folded_rhs_and(datum/fld_box/a, datum/fld_box/b, list/l)
    return (a.x &&= (0 ? l.len : b.y))

/proc/fld_op_rhs_clobber_sources(datum/fld_box/a, datum/fld_box/b, list/l)
    var/r1 = (a.x ||= fld_clobber_call(b, 10))
    a.x = 0
    var/r2 = (a.x ||= l[2])
    a.x = 0
    var/r3 = (a.x ||= global.fld_gval)
    return "[r1],[r2],[r3]"

/proc/fld_op_nest_same_or_or_dirty(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/r = (a.x ||= (a.y ||= a.z))
    return t ? r : r

/proc/fld_op_nest_same_and_and(datum/fld_box/a)
    return (a.x &&= (a.y &&= a.z))

/proc/fld_op_nest_same_or_and(datum/fld_box/a)
    return (a.x ||= (a.y &&= a.z))

/proc/fld_op_nest_same_and_or(datum/fld_box/a)
    return (a.x &&= (a.y ||= a.z))

/proc/fld_op_nest_depth_ab_a(datum/fld_box/a)
    return (a.b.x ||= (a.x ||= a.b.y))

/proc/fld_op_nest_depth_a_ab(datum/fld_box/a)
    return (a.x ||= (a.b.x ||= a.y))

/proc/fld_op_nest_diff_or_or_val(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a.x ||= (b.x ||= c.y))

/proc/fld_op_nest_diff_or_and(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a.x ||= (b.x &&= c.y))

/proc/fld_op_nest_diff_and_or(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a.x &&= (b.x ||= c.y))

/proc/fld_op_nest_triple_or(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c, datum/fld_box/d)
    return (a.x ||= (b.x ||= (c.x ||= d.y)))

/proc/fld_op_nest_rhs_bin_az(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a.x ||= ((b.x ||= c.y) + a.z))

/proc/fld_op_nest_rhs_bin_bz(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a.x ||= ((b.x &&= c.y) + b.z))

/proc/fld_op_nest_rhs_call_arg(datum/fld_box/a, datum/fld_box/b)
    return (a.x ||= fld_mix2(b.x ||= a.y, a.z))

/proc/fld_op_snest_or_or(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.x ||= (b?.x ||= c.y))

/proc/fld_op_snest_and_and(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.x &&= (b?.x &&= c.y))

/proc/fld_op_snest_same_or_or(datum/fld_box/a)
    return (a?.x ||= (a?.y ||= a.z))

/proc/fld_op_snest_ab_a_or(datum/fld_box/a, datum/fld_box/b)
    return (a?.b.x ||= (a?.x ||= b.y))

/proc/fld_op_snest_multi_or(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.b.x ||= (b?.b.x ||= c?.b.y))

/proc/fld_op_snest_plain_outer(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.x = (b?.y ||= c.y))

/proc/fld_op_snest_ab_plain_outer(datum/fld_box/a, datum/fld_box/c)
    return (a?.b.x = (c?.x ||= a.y))

/proc/fld_op_snest_or_outer_plain(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.x ||= (b?.y = c.y))

/proc/fld_op_snest_add_outer_or(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.x += (b?.y ||= c.y))

/proc/fld_op_snest_or_outer_add(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    return (a?.x ||= (b?.y += c.y))

/proc/fld_op_snest_adj_az(datum/fld_box/a, datum/fld_box/b, datum/fld_box/c)
    a?.x ||= (b?.x ||= c.y)
    return a?.z

/proc/fld_op_plain_set_dirty_followup(datum/fld_box/a, datum/fld_box/b, datum/fld_box/other)
    var/t = other.z
    a.b.x = b.y
    var/az = a.b.z
    return t ? az : az

/proc/fld_op_plain_set_val_chain(datum/fld_box/a, datum/fld_box/b)
    return a.b.x + (a.b.x = b.y)

/proc/fld_op_safe_set_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.x = fld_bump(b.y))

/proc/fld_op_safe_ab_set(datum/fld_box/a, datum/fld_box/b)
    a?.b.x = b.y

/proc/fld_op_safe_name_set(obj/fld_item/p, obj/fld_item/b)
    p?.name = b.val

/proc/fld_op_safe_colon_set(u, datum/fld_box/b)
    return (u?:x = fld_bump(b.y))

/proc/fld_op_assign_into_ord(datum/fld_box/a, datum/fld_box/b)
    a.x := b.y
    a.b.x := b.z

/proc/fld_op_assign_into_safe_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.x := fld_bump(b.y))

/proc/fld_op_assign_into_safe_ab(datum/fld_box/a, datum/fld_box/b)
    a?.b.x := b.y

/proc/fld_op_arith_ord_all(datum/fld_box/a, datum/fld_box/b)
    a.x += b.y
    a.b.x -= b.z
    a.y *= b.w
    a.z /= b.n
    a.w %= b.n
    a.n %%= b.y
    return a.b.z

/proc/fld_op_arith_val_followup(datum/fld_box/a, datum/fld_box/b)
    return (a.b.x += b.y) + a.b.x

/proc/fld_op_arith_builtin(obj/fld_item/p, obj/fld_item/b, list/l, datum/fld_box/db)
    p.name = "A:"
    p.name += b.val
    l.len += db.n
    l.len -= 1

/proc/fld_op_arith_safe_all(datum/fld_box/a, datum/fld_box/b)
    var/r = (a?.x += fld_bump(b.y))
    a?.b.x -= b.z
    a?.b?.y *= 3
    a?.z /= b.n
    a?.w %= b.n
    a?.n %%= b.y
    return r

/proc/fld_op_arith_safe_colon(u, datum/fld_box/b)
    return (u?:x += fld_bump(b.y))

/proc/fld_op_bit_ord_all(datum/fld_box/a, datum/fld_box/b)
    a.x |= b.y
    a.b.x &= b.z
    a.y ^= b.w
    a.z <<= b.n
    a.w >>= b.n
    return a.b.z

/proc/fld_op_bit_val_ord(datum/fld_box/a, datum/fld_box/b)
    return (a.x |= b.y)

/proc/fld_op_bit_safe_all(datum/fld_box/a, datum/fld_box/b)
    var/r = (a?.x |= fld_bump(b.y))
    a?.b.x &= b.z
    a?.y ^= b.w
    a?.z <<= b.n
    a?.w >>= b.n
    return r

/proc/fld_op_bit_safe_val(datum/fld_box/a, datum/fld_box/b)
    return (a?.x ^= fld_bump(b.y))

/proc/fld_op_unary_inc_dec_ord(datum/fld_box/a, datum/fld_box/other)
    var/t = other.z
    var/p1 = a.x++
    var/p2 = ++a.y
    var/p3 = a.z--
    var/p4 = --a.w
    var/list/res = list(p1, p2, p3, p4)
    return t ? res : res

/proc/fld_op_unary_ab_post_sum(datum/fld_box/a)
    return a.b.x++ + a.b.x

/proc/fld_op_unary_ab_pre_sum(datum/fld_box/a)
    return ++a.b.x + a.b.x

/proc/fld_op_unary_colon(u)
    var/r1 = u:x++
    var/r2 = --u:y
    return r1 * 100 + r2

/proc/fld_op_unary_list_len(list/l)
    var/old_len = l.len++
    var/after_dec = --l.len
    return old_len * 10 + after_dec

/proc/fld_op_unary_val_ord(datum/fld_box/a)
    return list(-a.x, !a.y, ~a.z, -a.b.x)

/proc/fld_op_unary_val_safe(datum/fld_box/a)
    return list(-a?.x, !a?.y, ~a?.z)

/proc/fld_test_cached_builtin_name_or()
    var/obj/fld_item/p
    var/obj/fld_item/b
    var/obj/fld_item/o
    var/datum/fld_bare/d

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_HELD")
    fld_op_name_or_held(p, b)
    CHECK_EQ(p.name, "R_HELD")
    CHECK_EQ(b.name, "B_N")
    CHECK_EQ(p.desc, "P_D")

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_FRESH")
    fld_op_name_or_fresh(p, b)
    CHECK_EQ(p.name, "R_FRESH")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    d = new()
    d.x = "R_FBARE"
    fld_op_name_or_fresh_bare(p, d)
    CHECK_EQ(p.name, "R_FBARE")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SKIP")
    fld_op_name_or_short(p, b)
    CHECK_EQ(p.name, "keep")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_DIRTY1")
    o = fld_mk_item("O_N", "O_D", "O_AX", "O_V")
    CHECK_EQ(fld_op_name_or_dirty_other(p, b, o), "O_AX")
    CHECK_EQ(p.name, "R_DIRTY1")
    CHECK_EQ(b.name, "B_N")
    CHECK_EQ(o.name, "O_N")

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_DIRTY2")
    CHECK_EQ(fld_op_name_or_dirty_rhs(p, b), "R_DIRTY2")
    CHECK_EQ(p.name, "R_DIRTY2")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D1", "P_AX1", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_HDESC")
    CHECK_EQ(fld_op_name_or_held_desc(p, b), "P_D1")
    CHECK_EQ(p.name, "R_HDESC")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D2", "P_AX2", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_HAX")
    CHECK_EQ(fld_op_name_or_held_ax(p, b), "P_AX2")
    CHECK_EQ(p.name, "R_HAX")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D3", "P_AX3", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_HSAME")
    CHECK_EQ(fld_op_name_or_held_same(p, b), "")
    CHECK_EQ(p.name, "R_HSAME")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_VALH")
    CHECK_EQ(fld_op_name_or_val_held(p, b), "R_VALH")
    CHECK_EQ(p.name, "R_VALH")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_VALF")
    CHECK_EQ(fld_op_name_or_val_fresh(p, b), "R_VALF")
    CHECK_EQ(p.name, "R_VALF")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D", "PRE:", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_EXPR")
    CHECK_EQ(fld_op_name_or_val_expr(p, b), "PRE:R_EXPR")
    CHECK_EQ(p.name, "R_EXPR")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DC", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DC", "B_AX", "R_COND")
    CHECK_EQ(fld_op_name_if_or(p, b), "T:P_DC")
    CHECK_EQ(p.name, "R_COND")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DC", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DC", "B_AX", "")
    CHECK_EQ(fld_op_name_if_or(p, b), "F:P_DC")
    CHECK_EQ(p.name, "")
    CHECK_EQ(b.name, "B_N")

/proc/fld_test_cached_builtin_name_or_bare()
    var/obj/fld_item/p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    var/datum/fld_bare/d = new()
    d.x = "R_BARE"
    CHECK_CALL(fld_op_name_or_held_bare(p, d))
    CHECK_EQ(p.name, "R_BARE")
    CHECK_EQ(d.x, "R_BARE")

/proc/fld_test_cached_builtin_name_and()
    var/obj/fld_item/p
    var/obj/fld_item/b

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_ANDH")
    fld_op_name_and_held(p, b)
    CHECK_EQ(p.name, "R_ANDH")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("INIT", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_ANDF")
    fld_op_name_and_fresh(p, b)
    CHECK_EQ(p.name, "R_ANDF")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SKIP")
    fld_op_name_and_short(p, b)
    CHECK_EQ(p.name, "")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_ANDVH")
    CHECK_EQ(fld_op_name_and_val_held(p, b), "R_ANDVH")
    CHECK_EQ(p.name, "R_ANDVH")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("INIT", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_ANDVF")
    CHECK_EQ(fld_op_name_and_val_fresh(p, b), "R_ANDVF")
    CHECK_EQ(p.name, "R_ANDVF")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DA", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DA", "B_AX", "R_CA")
    CHECK_EQ(fld_op_name_if_and(p, b), "T:P_DA")
    CHECK_EQ(p.name, "R_CA")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DA", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DA", "B_AX", "")
    CHECK_EQ(fld_op_name_if_and(p, b), "F:P_DA")
    CHECK_EQ(p.name, "")
    CHECK_EQ(b.name, "B_N")

/proc/fld_test_cached_builtin_name_and_bare()
    var/obj/fld_item/p = fld_mk_item("", "P_D", "P_AX", "P_V")
    var/datum/fld_bare/d = new()
    d.x = "R_ANDB"
    CHECK_CALL(fld_op_name_and_held_bare(p, d))
    CHECK_EQ(p.name, "R_ANDB")
    CHECK_EQ(d.x, "R_ANDB")

/proc/fld_test_builtin_desc_tag_custom()
    var/obj/fld_item/p
    var/obj/fld_item/b

    p = fld_mk_item("P_N", "", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RD_F")
    fld_op_desc_or_fresh(p, b)
    CHECK_EQ(p.desc, "RD_F")
    CHECK_EQ(b.desc, "B_D")

    p = fld_mk_item("P_N", "OLD", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RD_H")
    fld_op_desc_or_held(p, b)
    CHECK_EQ(p.desc, "RD_H")
    CHECK_EQ(b.desc, "B_D")

    p = fld_mk_item("P_N", "OLD", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RD_A")
    fld_op_desc_and_held(p, b)
    CHECK_EQ(p.desc, "RD_A")
    CHECK_EQ(b.desc, "B_D")

    p = fld_mk_item("P_N", "P_D", "", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RX_F")
    fld_op_ax_or_fresh(p, b)
    CHECK_EQ(p.ax, "RX_F")
    CHECK_EQ(b.ax, "B_AX")

    p = fld_mk_item("P_N", "P_D", "OLD", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RX_H")
    fld_op_ax_or_held(p, b)
    CHECK_EQ(p.ax, "RX_H")
    CHECK_EQ(b.ax, "B_AX")

    p = fld_mk_item("P_N", "P_D", "OLD", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RX_A")
    fld_op_ax_and_held(p, b)
    CHECK_EQ(p.ax, "RX_A")
    CHECK_EQ(b.ax, "B_AX")

    p = fld_mk_item("P_N1", "P_D", "", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RX_N")
    CHECK_EQ(fld_op_ax_after_name(p, b), "P_N1")
    CHECK_EQ(p.ax, "RX_N")
    CHECK_EQ(b.ax, "B_AX")

    var/datum/fld_named/np = new()
    var/datum/fld_named/nb = new()
    np.name = "OLD"
    nb.name = "NB_N"
    nb.x = "R_DN"
    fld_op_custom_datum_name_held(np, nb)
    CHECK_EQ(np.name, "R_DN")
    CHECK_EQ(nb.name, "NB_N")

    var/datum/fld_box/dp
    var/datum/fld_box/db
    try
        dp = new("DP", "DP_X")
        db = new("DB", "fld_t_r1")
        db.tag = "fld_t_b1"
        fld_op_tag_or_fresh(dp, db)
        CHECK_EQ(dp.tag, "fld_t_r1")
        CHECK_EQ(db.tag, "fld_t_b1")
        dp.tag = null
        db.tag = null

        dp = new("DP", "DP_X")
        db = new("DB", "fld_t_r2")
        dp.tag = "fld_t_old2"
        db.tag = "fld_t_b2"
        fld_op_tag_or_held(dp, db)
        CHECK_EQ(dp.tag, "fld_t_r2")
        CHECK_EQ(db.tag, "fld_t_b2")
        dp.tag = null
        db.tag = null

        dp = new("DP", "DP_X")
        db = new("DB", "fld_t_r3")
        db.tag = "fld_t_b3"
        fld_op_tag_and_held(dp, db)
        CHECK_EQ(dp.tag, "fld_t_r3")
        CHECK_EQ(db.tag, "fld_t_b3")
        dp.tag = null
        db.tag = null

        dp = new("DP", "DP_X")
        db = new("DB", "fld_t_r4")
        db.tag = "fld_t_b4"
        CHECK_EQ(fld_op_tag_or_val(dp, db), "fld_t_r4")
        CHECK_EQ(dp.tag, "fld_t_r4")
        CHECK_EQ(db.tag, "fld_t_b4")
        dp.tag = null
        db.tag = null

        dp = new("DP", "DP_X")
        db = new("DB", "fld_t_r5")
        db.tag = "fld_t_b5"
        CHECK_EQ(fld_op_tag_and_val(dp, db), "fld_t_r5")
        CHECK_EQ(dp.tag, "fld_t_r5")
        CHECK_EQ(db.tag, "fld_t_b5")
        dp.tag = null
        db.tag = null
    catch(var/exception/e)
        if(dp)
            dp.tag = null
        if(db)
            db.tag = null
        throw e

    var/list/ll = list("x")
    db = new("DB")
    db.n = 3
    db.len = 99
    db.a = 55
    fld_op_list_len_or_held(ll, db)
    CHECK_EQ(ll.len, 3)
    CHECK_EQ(db.len, 99)

    ll = list("x")
    db = new("DB")
    db.n = 4
    db.len = 99
    fld_op_list_len_and_held(ll, db)
    CHECK_EQ(ll.len, 4)
    CHECK_EQ(db.len, 99)

    var/matrix/mm = matrix()
    db = new("DB")
    db.n = 7
    db.a = 55
    fld_op_matrix_a_or_held(mm, db)
    CHECK_EQ(mm.a, 7)
    CHECK_EQ(db.a, 55)

/proc/fld_test_builtin_world()
    var/saved_name = world.name
    var/saved_status = world.status
    var/obj/fld_item/b
    var/obj/fld_item/bo
    var/datum/fld_bare/d = new()
    d.x = "RW_BARE"
    var/list/ll = list("RW_LIST")
    var/exception/caught = null

    try
        world.name = ""
        world.status = "WS0"
        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_01", "ic", "B_S")
        fld_op_world_name_or_fresh(b)
        CHECK_EQ(world.name, "RW_01")
        CHECK_EQ(b.name, "B_N")

        world.name = ""
        fld_op_world_name_or_bare(d)
        CHECK_EQ(world.name, "RW_BARE")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_HELD", "ic", "B_S")
        world.name = "OLD"
        fld_op_world_name_or_held(b)
        CHECK_EQ(world.name, "RW_HELD")
        CHECK_EQ(b.name, "B_N")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_SKIP", "ic", "B_S")
        fld_op_world_name_or_short(b)
        CHECK_EQ(world.name, "wn_keep")
        CHECK_EQ(b.name, "B_N")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_DIRTY", "ic", "B_S")
        world.name = ""
        CHECK_EQ(fld_op_world_name_or_dirty(b), "RW_DIRTY")
        CHECK_EQ(world.name, "RW_DIRTY")
        CHECK_EQ(b.name, "B_N")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_VAL", "ic", "B_S")
        CHECK_EQ(fld_op_world_name_or_val(b), "RW_VAL")
        CHECK_EQ(world.name, "RW_VAL")
        CHECK_EQ(b.name, "B_N")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_AND", "ic", "B_S")
        fld_op_world_name_and_held(b)
        CHECK_EQ(world.name, "RW_AND")
        CHECK_EQ(b.name, "B_N")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_ANDV", "ic", "B_S")
        CHECK_EQ(fld_op_world_name_and_val(b), "RW_ANDV")
        CHECK_EQ(world.name, "RW_ANDV")
        CHECK_EQ(b.name, "B_N")

        fld_reset()
        fld_op_world_name_or_call()
        CHECK_EQ(world.name, "wn_call")
        CHECK_EQ(fld_rhs_calls, 1)

        fld_op_world_name_or_list(ll)
        CHECK_EQ(world.name, "RW_LIST")

        b = fld_mk_item("B_N", "B_D", "B_AX", "B_V", "ic", "B_S")
        bo = fld_mk_item("BO_N", "BO_D", "BO_AX", "RW_CHAIN", "ic", "BO_S")
        b.ao = bo
        fld_op_world_name_or_chain(b)
        CHECK_EQ(world.name, "RW_CHAIN")
        CHECK_EQ(bo.name, "BO_N")

        world.name = "WN_HOLD"
        world.status = ""
        b = fld_mk_item("B_N", "B_D", "B_AX", "WS_SET", "ic", "B_S")
        CHECK_EQ(fld_op_world_status_held_name(b), "WN_HOLD")
        CHECK_EQ(world.status, "WS_SET")
        CHECK_EQ(b.status, "B_S")

        world.status = "WS_FOL"
        b = fld_mk_item("B_N", "B_D", "B_AX", "WN_FOL", "ic", "B_S")
        CHECK_EQ(fld_op_world_name_followup_status(b), "WS_FOL")
        CHECK_EQ(world.name, "WN_FOL")
        CHECK_EQ(b.name, "B_N")

        world.name = ""
        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_SF", "ic", "B_S")
        fld_op_world_safe_or_fresh(b)
        CHECK_EQ(world.name, "RW_SF")
        CHECK_EQ(b.name, "B_N")

        b = fld_mk_item("B_N", "B_D", "B_AX", "RW_SH", "ic", "B_S")
        fld_op_world_safe_or_held(b)
        CHECK_EQ(world.name, "RW_SH")
        CHECK_EQ(b.name, "B_N")
    catch(var/exception/e)
        caught = e

    world.name = saved_name
    world.status = saved_status
    if(caught)
        throw caught

/proc/fld_test_builtin_rhs_and_receivers()
    var/obj/fld_item/p
    var/obj/fld_item/b
    var/obj/fld_item/bo
    var/list/ll = list("RL_1")

    p = fld_mk_item("OLD", "P_SELF", "P_AX", "P_V")
    fld_op_name_rhs_lit(p)
    CHECK_EQ(p.name, "lit_rhs")

    fld_op_name_rhs_self_desc(p)
    CHECK_EQ(p.name, "P_SELF")

    p = fld_mk_item("", "P_D", "P_AX1", "P_V")
    bo = fld_mk_item("PO_N", "PO_D", "PO_AX", "R_OWN")
    p.ao = bo
    CHECK_EQ(fld_op_name_rhs_own_chain(p), "P_AX1")
    CHECK_EQ(p.name, "R_OWN")
    CHECK_EQ(bo.name, "PO_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "B_V")
    bo = fld_mk_item("BO_N", "BO_D", "BO_AX", "R_OTH")
    b.ao = bo
    fld_op_name_rhs_other_chain(p, b)
    CHECK_EQ(p.name, "R_OTH")
    CHECK_EQ(bo.name, "BO_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SAFE")
    fld_op_name_rhs_safe_field(p, b)
    CHECK_EQ(p.name, "R_SAFE")
    CHECK_EQ(b.name, "B_N")

    fld_op_name_rhs_safe_field(p, null)
    CHECK_EQ(p.name, null)

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    fld_op_name_rhs_list(p, ll)
    CHECK_EQ(p.name, "RL_1")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "B_V")
    b.l = list("R_BL1")
    fld_op_name_rhs_field_list(p, b)
    CHECK_EQ(p.name, "R_BL1")
    CHECK_EQ(b.name, "B_N")

    fld_reset()
    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_METH")
    fld_op_name_rhs_method(p, b)
    CHECK_EQ(p.name, "R_METH")
    CHECK_EQ(b.name, "B_N")
    CHECK_EQ(fld_rhs_calls, 1)

    fld_reset()
    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_GCALL")
    fld_op_name_rhs_global_call(p, b)
    CHECK_EQ(p.name, "R_GCALL")
    CHECK_EQ(b.name, "B_N")
    CHECK_EQ(fld_rhs_calls, 1)

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_EMB")
    fld_op_name_rhs_embed(p, b)
    CHECK_EQ(p.name, "e:R_EMB")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D", "P_AXT", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_TERN")
    CHECK_EQ(fld_op_name_rhs_ternary(p, b), "P_AXT")
    CHECK_EQ(p.name, "R_TERN")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("", "P_D", "P_AXT", "P_V")
    CHECK_EQ(fld_op_name_rhs_ternary(p, null), "P_AXT")
    CHECK_EQ(p.name, "fb")

    var/datum/fld_box/dp
    var/datum/fld_box/db
    try
        dp = new("DP", "DX_1")
        db = new("DB", "fld_tr_own")
        db.tag = "fld_tb_own"
        dp.b = db
        CHECK_EQ(fld_op_tag_rhs_own_chain(dp), "DX_1")
        CHECK_EQ(dp.tag, "fld_tr_own")
        CHECK_EQ(db.tag, "fld_tb_own")
        dp.tag = null
        db.tag = null

        dp = new("DP", "DX_1")
        db = new("DB", "fld_tr_tern")
        db.tag = "fld_tb_tern"
        CHECK_EQ(fld_op_tag_rhs_ternary(dp, db), "DX_1")
        CHECK_EQ(dp.tag, "fld_tr_tern")
        CHECK_EQ(db.tag, "fld_tb_tern")
        dp.tag = null
        db.tag = null

        dp = new("DP", "DX_1")
        CHECK_EQ(fld_op_tag_rhs_ternary(dp, null), "DX_1")
        CHECK_EQ(dp.tag, "fld_fb")
        dp.tag = null

        fld_reset()
        p = fld_mk_item("P_N", "P_D", "P_AX", "P_V")
        var/obj/fld_item/t = fld_mk_item("", "T_D", "T_AX", "T_V")
        p.ao = t
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_CM")
        fld_op_call_method_name_or(p, b)
        CHECK_EQ(t.name, "R_CM")
        CHECK_EQ(b.name, "B_N")
        CHECK_EQ(fld_recv_calls, 1)

        fld_reset()
        p = fld_mk_item("P_N", "P_D", "P_AX", "P_V")
        t = fld_mk_item("", "T_D", "T_AX", "T_V")
        p.ao = t
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_CMV")
        CHECK_EQ(fld_op_call_method_name_val(p, b), "R_CMV")
        CHECK_EQ(t.name, "R_CMV")
        CHECK_EQ(b.name, "B_N")
        CHECK_EQ(fld_recv_calls, 1)

        fld_reset()
        t = fld_mk_item("", "T_D", "T_AX", "T_V")
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_CG")
        fld_op_call_global_name_or(t, b)
        CHECK_EQ(t.name, "R_CG")
        CHECK_EQ(b.name, "B_N")
        CHECK_EQ(fld_recv_calls, 1)

        fld_reset()
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_CNULL")
        var/null_res = 1
        CHECK_CALL(null_res = fld_op_call_null_safe_name(b))
        CHECK_EQ(null_res, null)
        CHECK_EQ(fld_recv_calls, 1)
        CHECK_EQ(fld_rhs_calls, 0)

        fld_gitem = fld_mk_item("", "G_D", "G_AX", "G_V")
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_GF")
        fld_op_gitem_name_or_fresh(b)
        CHECK_EQ(fld_gitem.name, "R_GF")
        CHECK_EQ(b.name, "B_N")

        fld_gitem = fld_mk_item("OLD", "G_D", "G_AX", "G_V")
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_GH")
        fld_op_gitem_name_or_held(b)
        CHECK_EQ(fld_gitem.name, "R_GH")
        CHECK_EQ(b.name, "B_N")

        fld_gitem = fld_mk_item("G_N", "G_D", "OLD", "G_V")
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_GAX")
        fld_op_gitem_ax_or_held(b)
        CHECK_EQ(fld_gitem.ax, "R_GAX")
        CHECK_EQ(b.ax, "B_AX")
        fld_gitem = null

        p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
        b = fld_mk_item("B_N", "B_D", "B_AX", "R_AL1")
        fld_op_alias_atom_name(p, b)
        CHECK_EQ(p.name, "R_AL1")
        CHECK_EQ(b.name, "B_N")

        p = fld_mk_item("OLD", "P_D", "P_AX", "R_SELF_ALIAS")
        fld_op_name_or_held(p, p)
        CHECK_EQ(p.name, "R_SELF_ALIAS")

        dp = new("DP", "DP_X")
        db = new("DB", "fld_al_r")
        db.tag = "fld_al_b"
        fld_op_alias_datum_tag(dp, db)
        CHECK_EQ(dp.tag, "fld_al_r")
        CHECK_EQ(db.tag, "fld_al_b")
        dp.tag = null
        db.tag = null
    catch(var/exception/e)
        fld_gitem = null
        if(dp)
            dp.tag = null
        if(db)
            db.tag = null
        throw e

/proc/fld_test_builtin_followups()
    var/obj/fld_item/p
    var/obj/fld_item/b

    p = fld_mk_item("", "P_DF", "P_AXF", "P_V")
    b = fld_mk_item("B_N", "B_DF", "B_AXF", "R_F1")
    CHECK_EQ(fld_op_followup_name_fresh_desc(p, b), "P_DF")
    CHECK_EQ(p.name, "R_F1")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DH", "P_AXH", "P_V")
    b = fld_mk_item("B_N", "B_DH", "B_AXH", "R_F2")
    CHECK_EQ(fld_op_followup_name_held_desc(p, b), "P_DH")
    CHECK_EQ(p.name, "R_F2")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DH", "P_AX3", "P_V")
    b = fld_mk_item("B_N", "B_DH", "B_AX3", "R_F3")
    CHECK_EQ(fld_op_followup_name_held_ax(p, b), "P_AX3")
    CHECK_EQ(p.name, "R_F3")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DA", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DA", "B_AX", "R_F4")
    CHECK_EQ(fld_op_followup_name_and_desc(p, b), "P_DA")
    CHECK_EQ(p.name, "R_F4")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DW", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DW", "B_AX", "R_F5")
    fld_op_followup_name_write_desc(p, b)
    CHECK_EQ(p.name, "R_F5")
    CHECK_EQ(p.desc, "written_after")
    CHECK_EQ(b.name, "B_N")
    CHECK_EQ(b.desc, "B_DW")

    p = fld_mk_item("", "P_D6", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D6", "B_AX", "R_F6")
    CHECK_EQ(fld_op_followup_held_desc_field(p, b), "P_D6|P_D6")
    CHECK_EQ(p.name, "R_F6")
    CHECK_EQ(b.name, "B_N")

    var/datum/fld_box/dp
    var/datum/fld_box/db
    try
        dp = new("DP", "P_X1")
        db = new("DB", "fld_f_r1")
        db.tag = "fld_f_b1"
        CHECK_EQ(fld_op_followup_tag_or_x(dp, db), "P_X1")
        CHECK_EQ(dp.tag, "fld_f_r1")
        CHECK_EQ(db.tag, "fld_f_b1")
        dp.tag = null
        db.tag = null

        dp = new("DP", "P_X2")
        db = new("DB", "fld_f_r2")
        db.tag = "fld_f_b2"
        CHECK_EQ(fld_op_followup_tag_short_x(dp, db), "P_X2")
        CHECK_EQ(dp.tag, "fld_tf_keep")
        CHECK_EQ(db.tag, "fld_f_b2")
        dp.tag = null
        db.tag = null

        dp = new("DP", "P_X3")
        db = new("DB", "fld_f_r3")
        db.tag = "fld_f_b3"
        CHECK_EQ(fld_op_followup_tag_and_x(dp, db), "P_X3")
        CHECK_EQ(dp.tag, "fld_f_r3")
        CHECK_EQ(db.tag, "fld_f_b3")
        dp.tag = null
        db.tag = null
    catch(var/exception/e)
        if(dp)
            dp.tag = null
        if(db)
            db.tag = null
        throw e

    var/datum/fld_box/a = new("A")
    var/obj/fld_item/t = fld_mk_item("OLD", "T_DF", "T_AX", "T_V")
    a.ao = t
    b = fld_mk_item("B_N", "B_DF", "B_AX", "R_F7")
    CHECK_EQ(fld_op_followup_chain_desc(a, b), "T_DF")
    CHECK_EQ(t.name, "R_F7")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_DS", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_DS", "B_AX", "R_F8")
    CHECK_EQ(fld_op_followup_safe_desc(p, b), "P_DS")
    CHECK_EQ(p.name, "R_F8")
    CHECK_EQ(b.name, "B_N")

/proc/fld_test_safe_builtin_null()
    var/obj/fld_item/b = fld_mk_item("B_N", "B_D", "B_AX", "RS_0")

    fld_reset()
    CHECK_VALUE(fld_op_safe_name_or_val(null, b), null)
    CHECK_VALUE(fld_op_safe_name_and_val(null, b), null)
    CHECK_VALUE(fld_op_safe_name_or_call(null, b), null)
    CHECK_VALUE(fld_op_safe_name_and_call(null, b), null)
    CHECK_CALL(fld_op_safe_chain_name_or(null, b))
    CHECK_EQ(fld_rhs_calls, 0)
    CHECK_EQ(b.name, "B_N")

/proc/fld_test_safe_builtin_logical()
    var/obj/fld_item/t
    var/obj/fld_item/p = fld_mk_item("", "P_D", "P_AX", "P_V")
    var/obj/fld_item/b = fld_mk_item("B_N", "B_D", "B_AX", "RS_F")
    fld_op_safe_name_or_fresh(p, b)
    CHECK_EQ(p.name, "RS_F")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_H")
    fld_op_safe_name_or_held(p, b)
    CHECK_EQ(p.name, "RS_H")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("INIT", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_AF")
    fld_op_safe_name_and_fresh(p, b)
    CHECK_EQ(p.name, "RS_AF")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_AH")
    fld_op_safe_name_and_held(p, b)
    CHECK_EQ(p.name, "RS_AH")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_VH")
    CHECK_EQ(fld_op_safe_name_or_val_held(p, b), "RS_VH")
    CHECK_EQ(p.name, "RS_VH")
    CHECK_EQ(b.name, "B_N")

    fld_reset()
    p = fld_mk_item("KEEP", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_NO")
    CHECK_EQ(fld_op_safe_name_or_call(p, b), "KEEP")
    CHECK_EQ(fld_rhs_calls, 0)

    p = fld_mk_item("", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_NO")
    CHECK_EQ(fld_op_safe_name_and_call(p, b), "")
    CHECK_EQ(fld_rhs_calls, 0)

    p = fld_mk_item("P_N", "P_D", "P_AX", "P_V")
    t = fld_mk_item("", "T_D", "T_AX", "T_V")
    var/obj/fld_item/can = fld_mk_item("CAN_N", "CAN_D", "CAN_AX", "CAN_V")
    p.ao = t
    t.ao = can
    b = fld_mk_item("B_N", "B_D", "B_AX", "RS_CH")
    fld_op_safe_chain_name_or(p, b)
    CHECK_EQ(t.name, "RS_CH")
    CHECK_EQ(can.name, "CAN_N")
    CHECK_EQ(b.name, "B_N")

/proc/fld_test_safe_chain_null()
    var/obj/fld_item/b = fld_mk_item("B_N", "B_D", "B_AX", "RS_DBL")
    CHECK_VALUE(fld_op_safe_dbl_name_or(null, b), null)
    var/obj/fld_item/p_mid = fld_mk_item("PM_N", "PM_D", "PM_AX", "PM_V")
    CHECK_VALUE(fld_op_safe_dbl_name_or(p_mid, b), null)

/proc/fld_test_safe_chain_target()
    var/obj/fld_item/p = fld_mk_item("P_N", "P_D", "P_AX", "P_V")
    var/obj/fld_item/t = fld_mk_item("", "T_D", "T_AX", "T_V")
    p.ao = t
    var/obj/fld_item/b = fld_mk_item("B_N", "B_D", "B_AX", "RS_DBL")
    CHECK_EQ(fld_op_safe_dbl_name_or(p, b), "RS_DBL")
    CHECK_EQ(t.name, "RS_DBL")
    CHECK_EQ(b.name, "B_N")

/proc/fld_test_same_receiver_logical()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/b = new("B", 201, 22, 88)
    var/datum/fld_box/a

    a = new("A", 0, 11)
    CHECK_CALL(fld_op_same_or_stmt_fresh(a))
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_CALL(fld_op_same_or_stmt_dirty(a, oth))
    CHECK_EQ(a.x, 11)
    CHECK_EQ(oth.x, 801)

    a = new("A", 1, 11)
    CHECK_CALL(fld_op_same_and_stmt_fresh(a))
    CHECK_EQ(a.x, 11)

    a = new("A", 1, 11)
    oth = new("OTH", 801, 811, 821)
    CHECK_CALL(fld_op_same_and_stmt_dirty(a, oth))
    CHECK_EQ(a.x, 11)
    CHECK_EQ(oth.x, 801)

    a = new("A", 0, 11)
    CHECK_VALUE(fld_op_same_or_val_fresh(a), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_VALUE(fld_op_same_or_val_dirty(a, oth), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 1, 11)
    CHECK_VALUE(fld_op_same_and_val_fresh(a), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 1, 11)
    CHECK_VALUE(fld_op_same_and_val_dirty(a, oth), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 5, 11)
    CHECK_EQ(fld_op_same_or_val_dirty(a, oth), 5)
    CHECK_EQ(a.x, 5)

    a = new("A", 0, 11)
    CHECK_EQ(fld_op_same_and_val_dirty(a, oth), 0)
    CHECK_EQ(a.x, 0)

    fld_reset()
    a = new("A", 0, 11)
    CHECK_VALUE(fld_op_same_or_call_dirty(a, oth), 11)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(fld_rhs_calls, 1)

    fld_reset()
    a = new("A", 0, 11)
    CHECK_VALUE(fld_op_same_or_arg_dirty(a, oth), 11)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(fld_rhs_calls, 1)

    a = new("A", 0, 11)
    CHECK_VALUE(fld_op_same_or_embed_dirty(a, oth), "e=11")
    CHECK_EQ(a.x, "e=11")

    a = new("A", 0, 11)
    CHECK_VALUE(fld_op_same_or_intervening(a, b), 33)
    CHECK_EQ(a.x, 33)

    b = new("B", 201, 22, 88)
    var/datum/fld_box/a1 = new("A1", 0, 11)
    var/datum/fld_box/a2 = new("A2", 1, 11)
    var/datum/fld_box/a3 = new("A3", 0, 11)
    var/datum/fld_box/a4 = new("A4", 1, 11)
    fld_op_diff_or_stmt(a1, b)
    fld_op_diff_and_stmt(a2, b)
    CHECK_EQ(fld_op_diff_or_val(a3, b), 22)
    CHECK_EQ(fld_op_diff_and_val(a4, b), 22)
    CHECK_EQ(a1.x, 22)
    CHECK_EQ(a2.x, 22)
    CHECK_EQ(a3.x, 22)
    CHECK_EQ(a4.x, 22)
    CHECK_EQ(b.x, 201)

/proc/fld_test_src_custom_logical()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/rhs = new("RHS", 301, 311, 321)
    var/datum/fld_box/a

    a = new("A", 0, 11)
    CHECK_CALL(a.fld_m_imp_or_stmt())
    CHECK_EQ(a.x, 11)

    a = new("A", 1, 11)
    CHECK_CALL(a.fld_m_imp_and_stmt())
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_imp_or_val(), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_imp_and_val(), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_CALL(a.fld_m_exp_or_stmt())
    CHECK_EQ(a.x, 11)

    a = new("A", 1, 11)
    CHECK_CALL(a.fld_m_exp_and_stmt())
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_exp_or_val(), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_exp_and_val(), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_mix_exp_imp_or(), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_mix_imp_exp_or(), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_mix_exp_imp_and(), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_mix_imp_exp_and(), 11)
    CHECK_EQ(a.x, 11)

    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_imp_or_held_src(), 11)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(a.z, 77)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_exp_and_held_bare(), 11)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(a.z, 77)

    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_imp_or_dirty(oth), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_exp_or_dirty(oth), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_imp_and_dirty(oth), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 1, 11)
    CHECK_VALUE(a.fld_m_exp_and_dirty(oth), 11)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(oth.x, 801)

    fld_reset()
    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_imp_or_call_arg(), 11)
    CHECK_EQ(a.x, 11)
    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_imp_or_method(), 11)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(fld_rhs_calls, 2)
    a = new("A", 0, 11)
    CHECK_VALUE(a.fld_m_imp_or_embed(), "v=11")
    CHECK_EQ(a.x, "v=11")

    a = fld_mk_safe_pair(0, 0)
    CHECK_VALUE(a.fld_m_safe_src_or_exp(), 111)
    CHECK_EQ(a.x, 111)
    a.x = 0
    CHECK_VALUE(a.fld_m_safe_src_or_imp(), 111)
    CHECK_EQ(a.x, 111)
    CHECK_VALUE(a.fld_m_safe_src_b_or(), 111)
    CHECK_EQ(a.b.x, 111)
    CHECK_EQ(a.b.b.x, 901)

    var/datum/fld_box/c1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/c2 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/c3 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/c4 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/c5 = fld_mk_chain(101, 205, 301)
    CHECK_VALUE(c1.fld_m_src_b_or_src_by_dirty(oth), 211)
    CHECK_VALUE(c2.fld_m_src_b_or_bare_y_dirty(oth), 111)
    CHECK_VALUE(c3.fld_m_bare_b_or_bare_by_dirty(oth), 211)
    CHECK_VALUE(c4.fld_m_bare_b_or_bare_y_dirty(oth), 111)
    CHECK_VALUE(c5.fld_m_bare_b_and_src_y_dirty(oth), 111)
    CHECK_EQ(c1.b.x, 211)
    CHECK_EQ(c2.b.x, 111)
    CHECK_EQ(c3.b.x, 211)
    CHECK_EQ(c4.b.x, 111)
    CHECK_EQ(c5.b.x, 111)
    CHECK_EQ(c1.x, 101)

    var/datum/fld_box/f1s = new("F1S", 105, 111, 121)
    var/datum/fld_box/f1t = new("F1T", 0, 111, 121)
    var/datum/fld_box/f2s = new("F2S", 105, 111, 121)
    var/datum/fld_box/f2t = new("F2T", 0, 111, 121)
    var/datum/fld_box/f3s = new("F3S", 0, 111, 121)
    var/datum/fld_box/f3t = new("F3T", 105, 111, 121)
    CHECK_EQ(f1s.fld_m_imp_or_adj_z(rhs, oth), 121)
    CHECK_EQ(f1t.fld_m_imp_or_adj_z(rhs, oth), 121)
    CHECK_EQ(f2s.fld_m_exp_or_adj_z(rhs, oth), 121)
    CHECK_EQ(f2t.fld_m_exp_or_adj_z(rhs, oth), 121)
    CHECK_EQ(f3s.fld_m_imp_and_adj_z(rhs, oth), 121)
    CHECK_EQ(f3t.fld_m_imp_and_adj_z(rhs, oth), 121)

/proc/fld_test_src_builtin_logical()
    var/obj/fld_item/p
    var/obj/fld_item/b

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V", "p_ic")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SRC1", "b_ic")
    p.fld_m_imp_name_or_held(b)
    CHECK_EQ(p.name, "R_SRC1")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V", "p_ic")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SRC2", "b_ic")
    p.fld_m_exp_name_or_held(b)
    CHECK_EQ(p.name, "R_SRC2")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V", "p_ic")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SRC3", "b_ic")
    p.fld_m_imp_name_and_held(b)
    CHECK_EQ(p.name, "R_SRC3")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V", "p_ic")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_SRC4", "b_ic")
    p.fld_m_exp_name_and_held(b)
    CHECK_EQ(p.name, "R_SRC4")
    CHECK_EQ(b.name, "B_N")

    try
        p = fld_mk_item("OLD", "P_D", "P_AX", "P_V", "p_ic")
        b = fld_mk_item("B_N", "B_D", "B_AX", "fld_sr_t1", "b_ic")
        p.tag = null
        b.tag = "fld_sb_t1"
        p.fld_m_bare_tag_after_ax(b)
        CHECK_EQ(p.tag, "fld_sr_t1")
        CHECK_EQ(b.tag, "fld_sb_t1")
        p.tag = null
        b.tag = null

        p = fld_mk_item("OLD", "P_D", "P_AX", "P_V", "p_ic")
        b = fld_mk_item("B_N", "B_D", "B_AX", "fld_sr_t2", "b_ic")
        b.tag = "fld_sb_t2"
        p.fld_m_bare_tag_after_src_ax(b)
        CHECK_EQ(p.tag, "fld_sr_t2")
        CHECK_EQ(b.tag, "fld_sb_t2")
        p.tag = null
        b.tag = null
    catch(var/exception/e)
        if(p)
            p.tag = null
        if(b)
            b.tag = null
        throw e

    p = fld_mk_item("P_N", "P_D", "", "P_V", "p_ic1")
    b = fld_mk_item("B_N", "B_D", "B_AX", "B_V", "b_ic")
    CHECK_EQ(p.fld_m_src_ax_or_src_ic(), "p_ic1")
    CHECK_EQ(p.ax, "p_ic1")
    p.ax = ""
    CHECK_EQ(p.fld_m_ax_or_ic(), "p_ic1")
    CHECK_EQ(p.ax, "p_ic1")
    p.ax = ""
    CHECK_EQ(p.fld_m_src_ax_or_ic(), "p_ic1")
    CHECK_EQ(p.ax, "p_ic1")
    p.ax = ""
    CHECK_EQ(p.fld_m_src_ax_or_other_ic(b), "b_ic")
    CHECK_EQ(p.ax, "b_ic")
    CHECK_EQ(b.ax, "B_AX")

    var/obj/fld_item/proto_inst = fld_mk_item("PR", "PR_D", "PR_AX", "PR_V", "mutated_ic")
    p.proto = proto_inst
    p.icon_state = ""
    CHECK_EQ(p.fld_m_ic_or_initial(), "ic_def")
    CHECK_EQ(p.icon_state, "ic_def")

/proc/fld_test_untyped_colon_logical()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/u
    var/datum/fld_box/v = new("V", 201, 22, 88)

    u = new("U", 0, 11)
    CHECK_VALUE(fld_op_untyped_same_or_fresh(u), 11)
    CHECK_EQ(u.x, 11)

    u = new("U", 0, 11)
    CHECK_VALUE(fld_op_untyped_same_or_dirty(u, oth), 11)
    CHECK_EQ(u.x, 11)
    CHECK_EQ(oth.x, 801)

    u = new("U", 1, 11)
    CHECK_VALUE(fld_op_untyped_same_and_dirty(u, oth), 11)
    CHECK_EQ(u.x, 11)

    u = new("U", 0, 11)
    CHECK_EQ(fld_op_untyped_diff_or(u, v), 22)
    CHECK_EQ(u.x, 22)
    CHECK_EQ(v.x, 201)

    var/datum/fld_box/c1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/c2 = fld_mk_chain(101, 0, 301)
    CHECK_VALUE(fld_op_untyped_ab_or_aby_dirty(c1, oth), 211)
    CHECK_EQ(c1.b.x, 211)
    CHECK_EQ(c1.x, 101)
    CHECK_VALUE(fld_op_untyped_ab_or_ay_dirty(c2, oth), 111)
    CHECK_EQ(c2.b.x, 111)
    CHECK_EQ(c2.x, 101)

/proc/fld_test_untyped_colon_builtin()
    var/obj/fld_item/p
    var/obj/fld_item/b

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_COL1")
    fld_op_colon_untyped_name_held(p, b)
    CHECK_EQ(p.name, "R_COL1")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_COL2")
    fld_op_colon_typed_name_held(p, b)
    CHECK_EQ(p.name, "R_COL2")
    CHECK_EQ(b.name, "B_N")

    p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    b = fld_mk_item("B_N", "B_D", "B_AX", "R_COL3")
    fld_op_colon_typed_ax_held(p, b)
    CHECK_EQ(p.ax, "R_COL3")
    CHECK_EQ(b.ax, "B_AX")

/proc/fld_test_untyped_colon_safe()
    var/datum/fld_box/u
    var/datum/fld_box/v = new("V", 201, 22, 88)

    CHECK_VALUE(fld_op_safe_colon_or_val(null, v), null)
    CHECK_VALUE(fld_op_safe_colon_and_val(null, v), null)
    u = new("U", 0, 11)
    CHECK_EQ(fld_op_safe_colon_or_val(u, v), 22)
    CHECK_EQ(u.x, 22)
    CHECK_EQ(v.x, 201)
    u.x = 1
    CHECK_EQ(fld_op_safe_colon_and_val(u, v), 22)
    CHECK_EQ(u.x, 22)
    CHECK_EQ(v.x, 201)

    var/datum/fld_box/sp = fld_mk_safe_pair(101, 0)
    CHECK_VALUE(fld_op_safe_colon_multi_or(null, v), null)
    CHECK_EQ(fld_op_safe_colon_multi_or(sp, v), 22)
    CHECK_EQ(sp.b.x, 22)
    CHECK_EQ(sp.b.b.x, 901)

    sp.b.x = 5
    v.y = 33
    CHECK_EQ(fld_op_safe_colon_dbl_and(sp, v), 33)
    CHECK_EQ(sp.b.x, 33)
    sp.b = null
    CHECK_VALUE(fld_op_safe_colon_dbl_and(sp, v), null)

/proc/fld_test_depth2_depth3_logical()
    var/datum/fld_box/b = new("B", 401, 411, 421)
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/othb = new("OTHB", 901, 911, 921)
    oth.b = othb

    var/datum/fld_box/a1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/a2 = fld_mk_chain(101, 205, 301)
    fld_op_ab_or_aby_stmt_fresh(a1)
    fld_op_ab_or_aby_stmt_fresh(a2)
    CHECK_EQ(a1.b.x, 211)
    CHECK_EQ(a1.x, 101)
    CHECK_EQ(a2.b.x, 205)

    var/datum/fld_box/d1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/d2 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/p1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/p2 = fld_mk_chain(101, 0, 301)
    CHECK_EQ(fld_op_ab_or_aby_val_dirty(d1, oth), 211)
    CHECK_EQ(d1.b.x, 211)
    CHECK_EQ(fld_op_ab_or_aby_dirty_d2(d2, oth), 211)
    CHECK_EQ(d2.b.x, 211)
    CHECK_EQ(fld_op_ab_or_aby_prewarm_a(p1), 211)
    CHECK_EQ(p1.b.x, 211)
    CHECK_EQ(fld_op_ab_or_aby_prewarm_ab(p2), 211)
    CHECK_EQ(p2.b.x, 211)
    CHECK_EQ(othb.x, 901)

    var/datum/fld_box/an1 = fld_mk_chain(101, 205, 301)
    var/datum/fld_box/an2 = fld_mk_chain(101, 0, 301)
    CHECK_EQ(fld_op_ab_and_aby_val_dirty(an1, oth), 211)
    CHECK_EQ(an1.b.x, 211)
    CHECK_EQ(fld_op_ab_and_aby_val_dirty(an2, oth), 0)
    CHECK_EQ(an2.b.x, 0)

    var/datum/fld_box/m1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/m2 = fld_mk_chain(101, 205, 301)
    var/datum/fld_box/m3 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/m4 = fld_mk_chain(101, 205, 301)
    CHECK_EQ(fld_op_ab_or_ay_val_dirty(m1, oth), 111)
    CHECK_EQ(m1.b.x, 111)
    CHECK_EQ(fld_op_ab_and_ay_val_dirty(m2, oth), 111)
    CHECK_EQ(m2.b.x, 111)
    CHECK_EQ(fld_op_ab_or_by_val_dirty(m3, b, oth), 411)
    CHECK_EQ(m3.b.x, 411)
    CHECK_EQ(fld_op_ab_and_by_val_dirty(m4, b, oth), 411)
    CHECK_EQ(m4.b.x, 411)
    CHECK_EQ(b.x, 401)

    var/datum/fld_box/br1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/br2 = fld_mk_chain(101, 0, 301)
    br2.y = 0
    CHECK_EQ(fld_op_ab_or_ay_or_by_dirty(br1, b, oth), 111)
    CHECK_EQ(br1.b.x, 111)
    CHECK_EQ(fld_op_ab_or_ay_or_by_dirty(br2, b, oth), 411)
    CHECK_EQ(br2.b.x, 411)

    var/datum/fld_box/u1 = fld_mk_chain(0, 201, 301)
    var/datum/fld_box/u2 = fld_mk_chain(105, 201, 301)
    CHECK_EQ(fld_op_a_or_aby_val_dirty(u1, oth), 211)
    CHECK_EQ(u1.x, 211)
    CHECK_EQ(u1.b.x, 201)
    CHECK_EQ(fld_op_a_and_aby_val_dirty(u2, oth), 211)
    CHECK_EQ(u2.x, 211)
    CHECK_EQ(u2.b.x, 201)

    var/datum/fld_box/mx1 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/mx2 = fld_mk_chain(101, 0, 301)
    CHECK_EQ(fld_op_ab_mix_ay_aby_dirty(mx1, oth), 322)
    CHECK_EQ(mx1.b.x, 322)
    CHECK_EQ(fld_op_ab_mix_aby_ay_dirty(mx2, oth), 322)
    CHECK_EQ(mx2.b.x, 322)

    var/datum/fld_box/t1 = fld_mk_chain(101, 201, 0)
    var/datum/fld_box/t2 = fld_mk_chain(101, 201, 0)
    var/datum/fld_box/t3 = fld_mk_chain(101, 201, 0)
    var/datum/fld_box/t4 = fld_mk_chain(101, 0, 301)
    var/datum/fld_box/t5 = fld_mk_chain(101, 201, 305)
    CHECK_EQ(fld_op_abc_or_abcy_dirty(t1, oth), 311)
    CHECK_EQ(t1.b.c.x, 311)
    CHECK_EQ(t1.b.x, 201)
    CHECK_EQ(fld_op_abc_or_aby_dirty(t2, oth), 211)
    CHECK_EQ(t2.b.c.x, 211)
    CHECK_EQ(fld_op_abc_or_ay_dirty(t3, oth), 111)
    CHECK_EQ(t3.b.c.x, 111)
    CHECK_EQ(fld_op_ab_or_abcy_dirty(t4, oth), 311)
    CHECK_EQ(t4.b.x, 311)
    CHECK_EQ(t4.b.c.x, 301)
    CHECK_EQ(fld_op_abc_and_aby_dirty(t5, oth), 211)
    CHECK_EQ(t5.b.c.x, 211)

    var/datum/fld_box/da = new("DA")
    var/obj/fld_item/it = fld_mk_item("", "T_D", "T_AX", "T_V")
    var/obj/fld_item/ib = fld_mk_item("B_N", "B_D", "B_AX", "R_CH1")
    da.ao = it
    fld_op_chain_ao_name_or_fresh(da, ib)
    CHECK_EQ(it.name, "R_CH1")
    CHECK_EQ(ib.name, "B_N")

    da = new("DA")
    it = fld_mk_item("OLD", "T_D", "T_AX", "T_V")
    ib = fld_mk_item("B_N", "B_D", "B_AX", "R_CH2")
    da.ao = it
    fld_op_chain_ao_name_or_held(da, ib)
    CHECK_EQ(it.name, "R_CH2")
    CHECK_EQ(ib.name, "B_N")

    da = new("DA")
    it = fld_mk_item("", "T_D", "T_AX", "T_V")
    ib = fld_mk_item("B_N", "B_D", "B_AX", "R_CH3")
    da.ao = it
    CHECK_EQ(fld_op_chain_ao_name_or_read(da, ib), "")
    CHECK_EQ(it.name, "R_CH3")
    CHECK_EQ(ib.name, "B_N")

    da = new("DA")
    it = fld_mk_item("OLD", "T_D", "T_AX", "T_V")
    ib = fld_mk_item("B_N", "B_D", "B_AX", "R_CH4")
    da.ao = it
    fld_op_chain_ao_name_and_held(da, ib)
    CHECK_EQ(it.name, "R_CH4")
    CHECK_EQ(ib.name, "B_N")

    var/obj/fld_item/ip = fld_mk_item("P_N", "P_D", "P_AX", "P_V")
    it = fld_mk_item("OLD", "T_D", "T_AX", "T_V")
    ib = fld_mk_item("B_N", "B_D", "B_AX", "R_CH5")
    ip.ao = it
    fld_op_chain_obj_ao_name_held(ip, ib)
    CHECK_EQ(it.name, "R_CH5")
    CHECK_EQ(ip.name, "P_N")
    CHECK_EQ(ib.name, "B_N")

    var/datum/fld_box/dt = fld_mk_chain(101, 201, 301)
    var/datum/fld_box/tb = new("TB", "fld_ct_r")
    try
        tb.tag = "fld_ct_b"
        fld_op_chain_b_tag_or(dt, tb)
        CHECK_EQ(dt.b.tag, "fld_ct_r")
        CHECK_EQ(tb.tag, "fld_ct_b")
        dt.b.tag = null
        tb.tag = null
    catch(var/exception/e)
        if(dt && dt.b)
            dt.b.tag = null
        if(tb)
            tb.tag = null
        throw e

/proc/fld_test_safe_custom_and_chains()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/b = new("B", 201, 222, 231)
    var/datum/fld_box/zbox = new("Z", 301, 333, 341)
    var/datum/fld_box/a

    a = new("A", 0, 15)
    CHECK_EQ(fld_op_safe_same_or_dirty(a, oth), 15)
    CHECK_EQ(a.x, 15)
    a.x = 0
    CHECK_EQ(fld_op_safe_same_safe_rhs_dirty(a, oth), 15)
    CHECK_EQ(a.x, 15)
    a.x = 1
    CHECK_EQ(fld_op_safe_same_and_dirty(a, oth), 15)
    CHECK_EQ(a.x, 15)
    CHECK_EQ(oth.x, 801)
    CHECK_EQ(fld_op_safe_same_or_dirty(null, oth), null)

    fld_reset()
    CHECK_EQ(fld_op_safe_diff_or_call(null, 50), null)
    CHECK_EQ(fld_op_safe_diff_and_call(null, 50), null)
    a = new("A", 7, 15)
    CHECK_EQ(fld_op_safe_diff_or_call(a, 50), 7)
    CHECK_EQ(a.x, 7)
    a.x = 0
    CHECK_EQ(fld_op_safe_diff_and_call(a, 50), 0)
    CHECK_EQ(a.x, 0)
    CHECK_EQ(fld_rhs_calls, 0)

    CHECK_EQ(fld_op_safe_diff_or_call(a, 51), 51)
    CHECK_EQ(a.x, 51)
    CHECK_EQ(fld_op_safe_diff_and_call(a, 52), 52)
    CHECK_EQ(a.x, 52)
    CHECK_EQ(fld_rhs_calls, 2)

    var/datum/fld_box/sp = fld_mk_safe_pair(101, 0)
    fld_op_safe_multi_or_stmt(sp, b)
    CHECK_EQ(sp.b.x, 222)
    CHECK_EQ(sp.b.b.x, 901)
    CHECK_EQ(b.x, 201)

    sp = fld_mk_safe_pair(101, 0)
    CHECK_EQ(fld_op_safe_multi_or_val(sp, b), 222)
    CHECK_EQ(sp.b.x, 222)
    CHECK_EQ(sp.b.b.x, 901)

    sp = fld_mk_safe_pair(101, 9)
    CHECK_EQ(fld_op_safe_multi_and_val(sp, b), 222)
    CHECK_EQ(sp.b.x, 222)
    CHECK_EQ(sp.b.b.x, 901)

    sp = fld_mk_safe_pair(101, 0)
    CHECK_EQ(fld_op_safe_dbl_or_val(sp, b), 222)
    CHECK_EQ(sp.b.x, 222)
    sp.b = null
    CHECK_EQ(fld_op_safe_dbl_or_val(sp, b), null)

    var/datum/fld_box/d3 = fld_mk_chain(101, 201, 0)
    CHECK_EQ(fld_op_safe_depth3_or_val(d3, b), 222)
    CHECK_EQ(d3.b.c.x, 222)
    CHECK_EQ(d3.b.x, 201)

    sp = fld_mk_safe_pair(101, 0)
    CHECK_EQ(fld_op_safe_multi_branch_ternary(sp, 1, b, zbox), 222)
    CHECK_EQ(sp.b.x, 222)
    CHECK_EQ(sp.b.b.x, 901)

    sp = fld_mk_safe_pair(101, 0)
    CHECK_EQ(fld_op_safe_multi_branch_ternary(sp, 0, b, zbox), 333)
    CHECK_EQ(sp.b.x, 333)
    CHECK_EQ(sp.b.b.x, 901)

    sp = fld_mk_safe_pair(101, 9)
    var/datum/fld_box/zero_y = new("ZY", 0, 0)
    CHECK_EQ(fld_op_safe_multi_branch_or(sp, zero_y, zbox), 333)
    CHECK_EQ(sp.b.x, 333)
    CHECK_EQ(sp.b.b.x, 901)

    sp = fld_mk_safe_pair(101, 0)
    CHECK_EQ(fld_op_safe_multi_branch_safe(sp, b), 222)
    CHECK_EQ(sp.b.x, 222)
    CHECK_EQ(sp.b.b.x, 901)
    sp = fld_mk_safe_pair(101, 0)
    CHECK_EQ(fld_op_safe_multi_branch_safe(sp, null), null)
    CHECK_EQ(sp.b.x, null)
    CHECK_EQ(sp.b.b.x, 901)

    var/datum/fld_box/s1 = fld_mk_chain(105, 205, 0)
    var/datum/fld_box/s2 = fld_mk_chain(0, 0, 0)
    CHECK_EQ(fld_op_safe_adj_read_a(null, b), null)
    CHECK_EQ(fld_op_safe_adj_read_a(s1, b), 121)
    CHECK_EQ(fld_op_safe_adj_read_a(s2, b), 121)
    CHECK_EQ(fld_op_safe_adj_read_b(null, b), 231)
    CHECK_EQ(fld_op_safe_adj_read_b(s1, b), 231)
    s2.x = 0
    CHECK_EQ(fld_op_safe_adj_read_b(s2, b), 231)
    CHECK_EQ(fld_op_safe_ab_adj_read_ab(null, b), null)
    CHECK_EQ(fld_op_safe_ab_adj_read_ab(s1, b), 221)
    CHECK_EQ(fld_op_safe_ab_adj_read_ab(s2, b), 221)
    s2.b.x = 0
    CHECK_EQ(fld_op_safe_ab_ay_adj_read_a(s2), 121)

/proc/fld_test_call_arg_survival()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/ret_o = new("RO", 701, 711, 721)
    var/datum/fld_box/ret_ab = new("RAB", 703, 713, 723)
    var/datum/fld_box/outer = new("OUT", 501, 511, 521)
    outer.ret = ret_o
    var/datum/fld_box/b = new("B", 201, 211, 221)

    fld_reset()
    var/datum/fld_box/a1 = new("A1", 0, 111, 121)
    var/datum/fld_box/a2 = new("A2", 105, 111, 121)
    CHECK_VALUE(fld_op_call_arg_same(outer, a1), ret_o)
    CHECK_EQ(fld_op_call_arg_diff_dirty(outer, a2, b, oth), ret_o)
    a2.x = 0
    CHECK_EQ(fld_op_call_arg_diff_dirty(outer, a2, b, oth), ret_o)
    CHECK_EQ(fld_op_call_arg_and_diff(outer, a1, b), ret_o)
    a1.x = 0
    CHECK_EQ(fld_op_call_arg_two(outer, a1, b), ret_o)
    CHECK_EQ(fld_trace, "tk:OUT(111);tk:OUT(105);tk:OUT(211);tk:OUT(211);tk2:OUT(211,521)")

    fld_reset()
    var/datum/fld_box/c0 = new("C0", 0, 311, 321)
    var/datum/fld_box/c1 = new("C1", 0, 311, 321)
    CHECK_EQ(fld_op_safe_call_arg_or(null, c0, b), null)
    CHECK_EQ(c0.x, 0)
    CHECK_EQ(fld_op_safe_call_arg_or(outer, c1, b), ret_o)
    CHECK_EQ(c1.x, 211)

    var/datum/fld_box/chain = fld_mk_chain(101, 201, 301)
    chain.b.ret = ret_ab
    var/datum/fld_box/c2 = new("C2", 0, 311, 321)
    CHECK_EQ(fld_op_safe_ab_call_arg_or(null, c2), null)
    CHECK_EQ(c2.x, 0)
    CHECK_EQ(fld_op_safe_ab_call_arg_or(chain, c2), ret_ab)
    CHECK_EQ(c2.x, 111)
    CHECK_EQ(fld_trace, "tk:OUT(211);tk:AB(111)")

/proc/fld_test_adjacent_reads_writes_cond()
    var/datum/fld_box/b = new("B", 301, 311, 321, 331)
    var/datum/fld_box/b0 = new("B0", 302, 0, 322, 332)
    var/datum/fld_box/oth = new("OTH", 801, 811, 821, 831)
    var/datum/fld_box/a_s
    var/datum/fld_box/a_t

    a_s = fld_mk_chain(105, 205, 0)
    a_t = fld_mk_chain(0, 0, 0)
    CHECK_EQ(fld_op_adj_same_or_dirty(a_s, oth), 121)
    CHECK_EQ(fld_op_adj_same_or_dirty(a_t, oth), 121)
    a_s.x = 0
    a_t.x = 105
    CHECK_EQ(fld_op_adj_same_and_dirty(a_s, oth), 121)
    CHECK_EQ(fld_op_adj_same_and_dirty(a_t, oth), 121)

    a_s = fld_mk_chain(105, 205, 0)
    a_t = fld_mk_chain(0, 0, 0)
    CHECK_EQ(fld_op_adj_diff_or_a(a_s, b), 121)
    CHECK_EQ(fld_op_adj_diff_or_a(a_t, b), 121)
    a_t.x = 0
    CHECK_EQ(fld_op_adj_diff_or_b(a_s, b), 321)
    CHECK_EQ(fld_op_adj_diff_or_b(a_t, b), 321)
    a_s.x = 0
    a_t.x = 105
    CHECK_EQ(fld_op_adj_diff_and_a(a_s, b), 121)
    CHECK_EQ(fld_op_adj_diff_and_a(a_t, b), 121)

    a_s = fld_mk_chain(101, 205, 0)
    a_t = fld_mk_chain(101, 0, 0)
    CHECK_EQ(fld_op_adj_ab_by_ab(a_s, b), 221)
    CHECK_EQ(fld_op_adj_ab_by_ab(a_t, b), 221)
    a_t.b.x = 0
    CHECK_EQ(fld_op_adj_ab_by_a(a_t, b), 121)
    a_t.b.x = 0
    CHECK_EQ(fld_op_adj_ab_by_b(a_t, b), 321)

    a_s = fld_mk_chain(105, 205, 0)
    a_t = fld_mk_chain(0, 0, 0)
    CHECK_EQ(fld_op_expr_or_plus_az(a_s, b), 226)
    CHECK_EQ(fld_op_expr_or_plus_az(a_t, b), 432)
    a_t.x = 0
    CHECK_EQ(fld_op_expr_or_plus_bz(a_s, b), 426)
    CHECK_EQ(fld_op_expr_or_plus_bz(a_t, b), 632)
    a_s.x = 0
    a_t.x = 105
    CHECK_EQ(fld_op_expr_and_plus_az(a_s, b), 121)
    CHECK_EQ(fld_op_expr_and_plus_az(a_t, b), 432)

    a_s = fld_mk_chain(101, 205, 0)
    a_t = fld_mk_chain(101, 0, 0)
    CHECK_EQ(fld_op_expr_ab_ay_plus_abz(a_s), 426)
    CHECK_EQ(fld_op_expr_ab_ay_plus_abz(a_t), 332)
    a_t.b.x = 0
    CHECK_EQ(fld_op_expr_ab_aby_plus_az(a_s), 326)
    CHECK_EQ(fld_op_expr_ab_aby_plus_az(a_t), 332)

    a_s = fld_mk_chain(105, 205, 0)
    a_t = fld_mk_chain(0, 0, 0)
    fld_op_adj_write_aw(a_s, b)
    fld_op_adj_write_aw(a_t, b)
    CHECK_EQ(a_s.w, 501)
    CHECK_EQ(a_t.w, 501)
    CHECK_EQ(b.w, 331)

    a_s = fld_mk_chain(101, 205, 0)
    a_t = fld_mk_chain(101, 0, 0)
    b = new("B", 301, 311, 321, 331)
    fld_op_adj_ab_write_abw(a_s, b)
    fld_op_adj_ab_write_abw(a_t, b)
    CHECK_EQ(a_s.b.w, 502)
    CHECK_EQ(a_t.b.w, 502)
    CHECK_EQ(a_t.w, 131)
    CHECK_EQ(b.w, 331)

    var/datum/fld_box/c1 = fld_mk_chain(105, 0, 0)
    var/datum/fld_box/c2 = fld_mk_chain(0, 0, 0)
    var/datum/fld_box/c3 = fld_mk_chain(0, 0, 0)
    CHECK_EQ(fld_op_if_or_read_az(c1, b), 121)
    CHECK_EQ(fld_op_if_or_read_az(c2, b), 121)
    CHECK_EQ(fld_op_if_or_read_az(c3, b0), -121)

    var/datum/fld_box/c4 = fld_mk_chain(0, 0, 0)
    var/datum/fld_box/c5 = fld_mk_chain(105, 0, 0)
    var/datum/fld_box/c6 = fld_mk_chain(105, 0, 0)
    CHECK_EQ(fld_op_if_and_read_az(c4, b), -121)
    CHECK_EQ(fld_op_if_and_read_az(c5, b), 121)
    CHECK_EQ(fld_op_if_and_read_az(c6, b0), -121)

/proc/fld_test_truthiness_shortcircuit_null()
    var/datum/fld_box/a1
    var/datum/fld_box/a2
    var/datum/fld_box/a3
    var/list/empty_l = list()

    fld_reset()
    a1 = new("A1", 5)
    a2 = new("A2", "ok")
    a3 = new("A3", empty_l)
    fld_op_sc_or_stmt(a1, 777)
    CHECK_EQ(a1.x, 5)
    CHECK_EQ(fld_op_sc_or_val(a2, 777), "ok")
    CHECK_EQ(fld_op_sc_or_val(a3, 777), empty_l)
    CHECK_EQ(fld_rhs_calls, 0)

    fld_reset()
    a1 = new("A1", null)
    a2 = new("A2", 0)
    a3 = new("A3", "")
    fld_op_sc_and_stmt(a1, 888)
    CHECK_EQ(a1.x, null)
    CHECK_EQ(fld_op_sc_and_val(a2, 888), 0)
    CHECK_EQ(fld_op_sc_and_val(a3, 888), "")
    CHECK_EQ(fld_rhs_calls, 0)

    fld_reset()
    CHECK_EQ(fld_op_sc_or_val(a1, 701), 701)
    CHECK_EQ(fld_op_sc_or_val(a2, 702), 702)
    CHECK_EQ(fld_op_sc_or_val(a3, 703), 703)
    CHECK_EQ(fld_rhs_calls, 3)

    fld_reset()
    a1 = new("A1", 1)
    a2 = new("A2", 0)
    a3 = new("A3", "hi")
    CHECK_EQ(fld_op_sc_and_val(a1, null), null)
    CHECK_EQ(a1.x, null)
    CHECK_EQ(fld_op_sc_or_val(a2, null), null)
    CHECK_EQ(a2.x, null)
    CHECK_EQ(fld_op_sc_and_val(a3, ""), "")
    CHECK_EQ(a3.x, "")
    a3.x = "hi"
    CHECK_EQ(fld_op_sc_and_val(a3, 0), 0)
    CHECK_EQ(a3.x, 0)
    CHECK_EQ(fld_rhs_calls, 4)

    var/list/l = list(101, 202)
    var/datum/fld_box/b = new("B", 0, 44, 88)
    a1 = new("A1", 0)
    CHECK_EQ(fld_op_folded_rhs_or(a1, 1, l), 2)
    a1.x = 0
    CHECK_EQ(fld_op_folded_rhs_or(a1, 0, l), 3)
    CHECK_EQ(fld_op_folded_rhs_and(a1, b, l), 44)

    fld_reset()
    a1.x = 0
    CHECK_EQ(fld_op_rhs_clobber_sources(a1, b, l), "10,202,300")
    CHECK_EQ(a1.x, 300)
    CHECK_EQ(fld_rhs_calls, 1)

    fld_reset()
    var/caught_or = 0
    try
        fld_op_sc_or_stmt(null, 555)
    catch(var/exception/e1)
        if(trimtext(e1.name) == "Cannot read null.x")
            caught_or = 1
    CHECK_EQ(caught_or, 1)
    CHECK_EQ(fld_rhs_calls, 0)

    var/caught_and = 0
    try
        fld_op_sc_and_stmt(null, 555)
    catch(var/exception/e2)
        if(trimtext(e2.name) == "Cannot read null.x")
            caught_and = 1
    CHECK_EQ(caught_and, 1)
    CHECK_EQ(fld_rhs_calls, 0)

/proc/fld_test_nested_ordinary_logical()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/c = new("C", 301, 311, 321)
    var/datum/fld_box/d = new("D", 401, 411, 421)

    var/datum/fld_box/a1 = new("A1", 105, 0, 121)
    var/datum/fld_box/a2 = new("A2", 0, 115, 121)
    var/datum/fld_box/a3 = new("A3", 0, 0, 121)
    CHECK_EQ(fld_op_nest_same_or_or_dirty(a1, oth), 105)
    CHECK_EQ(a1.y, 0)
    CHECK_EQ(fld_op_nest_same_or_or_dirty(a2, oth), 115)
    CHECK_EQ(a2.x, 115)
    CHECK_EQ(fld_op_nest_same_or_or_dirty(a3, oth), 121)
    CHECK_EQ(a3.x, 121)
    CHECK_EQ(a3.y, 121)

    a1 = new("A1", 0, 115, 121)
    a2 = new("A2", 105, 0, 121)
    a3 = new("A3", 105, 115, 121)
    CHECK_EQ(fld_op_nest_same_and_and(a1), 0)
    CHECK_EQ(a1.y, 115)
    CHECK_EQ(fld_op_nest_same_and_and(a2), 0)
    CHECK_EQ(a2.x, 0)
    CHECK_EQ(fld_op_nest_same_and_and(a3), 121)
    CHECK_EQ(a3.x, 121)
    CHECK_EQ(a3.y, 121)

    a1 = new("A1", 0, 115, 121)
    a2 = new("A2", 105, 0, 121)
    CHECK_EQ(fld_op_nest_same_or_and(a1), 121)
    CHECK_EQ(a1.x, 121)
    CHECK_EQ(fld_op_nest_same_and_or(a2), 121)
    CHECK_EQ(a2.x, 121)

    var/datum/fld_box/p1 = fld_mk_chain(0, 0, 0)
    var/datum/fld_box/p2 = fld_mk_chain(0, 0, 0)
    CHECK_EQ(fld_op_nest_depth_ab_a(p1), 211)
    CHECK_EQ(p1.x, 211)
    CHECK_EQ(p1.b.x, 211)
    CHECK_EQ(fld_op_nest_depth_a_ab(p2), 111)
    CHECK_EQ(p2.x, 111)
    CHECK_EQ(p2.b.x, 111)

    var/datum/fld_box/b1 = new("B1", 0, 211, 221)
    var/datum/fld_box/b2 = new("B2", 205, 211, 221)
    a1 = new("A1", 0, 111, 121)
    a2 = new("A2", 0, 111, 121)
    a3 = new("A3", 105, 111, 121)
    CHECK_EQ(fld_op_nest_diff_or_or_val(a1, b1, c), 311)
    CHECK_EQ(a1.x, 311)
    CHECK_EQ(b1.x, 311)
    CHECK_EQ(fld_op_nest_diff_or_and(a2, b2, c), 311)
    CHECK_EQ(a2.x, 311)
    CHECK_EQ(b2.x, 311)
    b1.x = 0
    CHECK_EQ(fld_op_nest_diff_and_or(a3, b1, c), 311)
    CHECK_EQ(a3.x, 311)
    CHECK_EQ(b1.x, 311)

    var/datum/fld_box/ta = new("TA", 0, 111, 121)
    var/datum/fld_box/tb = new("TB", 0, 211, 221)
    var/datum/fld_box/tc = new("TC", 0, 311, 321)
    CHECK_EQ(fld_op_nest_triple_or(ta, tb, tc, d), 411)
    CHECK_EQ(ta.x, 411)
    CHECK_EQ(tb.x, 411)
    CHECK_EQ(tc.x, 411)

    fld_reset()
    a1 = new("A1", 0, 111, 121)
    b1 = new("B1", 0, 211, 221)
    CHECK_EQ(fld_op_nest_rhs_bin_az(a1, b1, c), 432)
    CHECK_EQ(a1.x, 432)
    CHECK_EQ(b1.x, 311)
    a1.x = 0
    b1.x = 205
    CHECK_EQ(fld_op_nest_rhs_bin_bz(a1, b1, c), 532)
    CHECK_EQ(a1.x, 532)
    CHECK_EQ(b1.x, 311)
    a1.x = 0
    b1.x = 0
    CHECK_EQ(fld_op_nest_rhs_call_arg(a1, b1), 232)
    CHECK_EQ(a1.x, 232)
    CHECK_EQ(b1.x, 111)
    CHECK_EQ(fld_trace, "m2(111,121)")

/proc/fld_test_nested_safe_logical()
    var/datum/fld_box/c = new("C", 301, 311, 321)
    var/datum/fld_box/a
    var/datum/fld_box/b

    b = new("B", 0, 211, 221)
    CHECK_VALUE(fld_op_snest_or_or(null, b, c), null)
    CHECK_EQ(b.x, 0)

    a = new("A", 0, 111, 121)
    CHECK_VALUE(fld_op_snest_or_or(a, null, c), null)
    CHECK_EQ(a.x, null)

    a = new("A", 0, 111, 121)
    b = new("B", 0, 211, 221)
    CHECK_EQ(fld_op_snest_or_or(a, b, c), 311)
    CHECK_EQ(a.x, 311)
    CHECK_EQ(b.x, 311)

    a = new("A", 105, 111, 121)
    b = new("B", 205, 211, 221)
    CHECK_EQ(fld_op_snest_and_and(a, b, c), 311)
    CHECK_EQ(a.x, 311)
    CHECK_EQ(b.x, 311)

    a = new("A", 0, 0, 121)
    CHECK_EQ(fld_op_snest_same_or_or(a), 121)
    CHECK_EQ(a.x, 121)
    CHECK_EQ(a.y, 121)

    var/datum/fld_box/sp = fld_mk_safe_pair(0, 0)
    CHECK_EQ(fld_op_snest_ab_a_or(sp, b), 211)
    CHECK_EQ(sp.x, 211)
    CHECK_EQ(sp.b.x, 211)
    CHECK_EQ(sp.b.b.x, 901)

    var/datum/fld_box/pa = fld_mk_safe_pair(101, 0)
    var/datum/fld_box/pb = fld_mk_safe_pair(102, 0)
    var/datum/fld_box/pc = fld_mk_safe_pair(103, 0)
    pc.b.y = 333
    CHECK_EQ(fld_op_snest_multi_or(pa, pb, pc), 333)
    CHECK_EQ(pa.b.x, 333)
    CHECK_EQ(pb.b.x, 333)
    CHECK_EQ(pa.b.b.x, 901)
    CHECK_EQ(pb.b.b.x, 901)

    a = new("A", 101, 111, 121)
    b = new("B", 201, 0, 221)
    CHECK_EQ(fld_op_snest_plain_outer(a, b, c), 311)
    CHECK_EQ(a.x, 311)
    CHECK_EQ(b.y, 311)

    sp = fld_mk_safe_pair(101, 201)
    var/datum/fld_box/c2 = new("C2", 0, 311, 321)
    CHECK_EQ(fld_op_snest_ab_plain_outer(sp, c2), 111)
    CHECK_EQ(sp.b.x, 111)
    CHECK_EQ(c2.x, 111)
    CHECK_EQ(sp.b.b.x, 901)

    a = new("A", 0, 111, 121)
    b = new("B", 201, 215, 221)
    CHECK_EQ(fld_op_snest_or_outer_plain(a, b, c), 311)
    CHECK_EQ(a.x, 311)
    CHECK_EQ(b.y, 311)

    a = new("A", 10, 111, 121)
    b = new("B", 201, 0, 221)
    CHECK_EQ(fld_op_snest_add_outer_or(a, b, c), 321)
    CHECK_EQ(a.x, 321)
    CHECK_EQ(b.y, 311)

    a = new("A", 0, 111, 121)
    b = new("B", 201, 20, 221)
    CHECK_EQ(fld_op_snest_or_outer_add(a, b, c), 331)
    CHECK_EQ(a.x, 331)
    CHECK_EQ(b.y, 331)

    a = new("A", 0, 111, 121)
    b = new("B", 0, 211, 221)
    CHECK_EQ(fld_op_snest_adj_az(a, b, c), 121)

/proc/fld_test_plain_and_assign_into()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/b = new("B", 201, 55, 66)
    var/datum/fld_box/a = fld_mk_chain(101, 10, 301)

    CHECK_EQ(fld_op_plain_set_dirty_followup(a, b, oth), 221)
    CHECK_EQ(a.b.x, 55)
    CHECK_EQ(b.x, 201)

    a.b.x = 10
    b.y = 5
    CHECK_EQ(fld_op_plain_set_val_chain(a, b), 15)
    CHECK_EQ(a.b.x, 5)

    fld_reset()
    CHECK_EQ(fld_op_safe_set_val(null, b), null)
    CHECK_EQ(fld_op_safe_colon_set(null, b), null)
    CHECK_EQ(fld_rhs_calls, 0)

    CHECK_EQ(fld_op_safe_set_val(a, b), 5)
    CHECK_EQ(a.x, 5)
    b.y = 9
    CHECK_EQ(fld_op_safe_colon_set(a, b), 9)
    CHECK_EQ(a.x, 9)
    CHECK_EQ(fld_rhs_calls, 2)

    var/datum/fld_box/sp = fld_mk_safe_pair(101, 201)
    b.y = 77
    fld_op_safe_ab_set(sp, b)
    CHECK_EQ(sp.b.x, 77)
    CHECK_EQ(sp.b.b.x, 901)

    var/obj/fld_item/p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    var/obj/fld_item/ib = fld_mk_item("B_N", "B_D", "B_AX", "NEW_N")
    fld_op_safe_name_set(null, ib)
    fld_op_safe_name_set(p, ib)
    CHECK_EQ(p.name, "NEW_N")
    CHECK_EQ(ib.name, "B_N")

    a = fld_mk_chain(1, 2, 3)
    b = new("B", 201, 41, 42)
    fld_op_assign_into_ord(a, b)
    CHECK_EQ(a.x, 41)
    CHECK_EQ(a.b.x, 42)
    CHECK_EQ(b.x, 201)

    fld_reset()
    CHECK_EQ(fld_op_assign_into_safe_val(null, b), null)
    CHECK_EQ(fld_rhs_calls, 0)
    a.x = 0
    CHECK_EQ(fld_op_assign_into_safe_val(a, b), 41)
    CHECK_EQ(a.x, 41)
    CHECK_EQ(b.x, 201)
    CHECK_EQ(fld_rhs_calls, 1)

    sp = fld_mk_safe_pair(101, 201)
    b.y = 88
    fld_op_assign_into_safe_ab(null, b)
    fld_op_assign_into_safe_ab(sp, b)
    CHECK_EQ(sp.b.x, 88)
    CHECK_EQ(sp.b.b.x, 901)

/proc/fld_test_compound_arith_fields()
    var/datum/fld_box/a = fld_mk_chain(10, 50, 0)
    a.y = 6
    a.z = 20
    a.w = 17
    a.n = 7.5
    var/datum/fld_box/b = new("B", 999, 2, 12, 7)
    b.n = 4

    CHECK_EQ(fld_op_arith_ord_all(a, b), 221)
    CHECK_EQ(a.x, 12)
    CHECK_EQ(a.b.x, 38)
    CHECK_EQ(a.y, 42)
    CHECK_EQ(a.z, 5)
    CHECK_EQ(a.w, 1)
    CHECK_EQ(a.n, 1.5)
    CHECK_EQ(b.x, 999)

    a.b.x = 10
    b.y = 5
    CHECK_EQ(fld_op_arith_val_followup(a, b), 30)
    CHECK_EQ(a.b.x, 15)

    var/obj/fld_item/p = fld_mk_item("OLD", "P_D", "P_AX", "P_V")
    var/obj/fld_item/ib = fld_mk_item("B_N", "B_D", "B_AX", "B_VAL")
    var/list/ll = list(1, 2)
    var/datum/fld_box/db = new("DB")
    db.n = 3
    db.len = 99
    fld_op_arith_builtin(p, ib, ll, db)
    CHECK_EQ(p.name, "A:B_VAL")
    CHECK_EQ(ib.name, "B_N")
    CHECK_EQ(ll.len, 4)
    CHECK_EQ(db.len, 99)

    fld_reset()
    CHECK_EQ(fld_op_arith_safe_all(null, b), null)
    CHECK_EQ(fld_op_arith_safe_colon(null, b), null)
    CHECK_EQ(fld_rhs_calls, 0)

    var/datum/fld_box/sp = fld_mk_safe_pair(10, 50)
    sp.b.y = 4
    sp.z = 20
    sp.w = 17
    sp.n = 7.5
    b.y = 2
    b.z = 12
    b.n = 4
    CHECK_EQ(fld_op_arith_safe_all(sp, b), 12)
    CHECK_EQ(sp.x, 12)
    CHECK_EQ(sp.b.x, 38)
    CHECK_EQ(sp.b.y, 12)
    CHECK_EQ(sp.z, 5)
    CHECK_EQ(sp.w, 1)
    CHECK_EQ(sp.n, 1.5)
    CHECK_EQ(sp.b.b.x, 901)
    CHECK_EQ(fld_op_arith_safe_colon(sp, b), 14)
    CHECK_EQ(sp.x, 14)
    CHECK_EQ(fld_rhs_calls, 2)

/proc/fld_test_compound_bitwise_fields()
    var/datum/fld_box/a = fld_mk_chain(5, 15, 0)
    a.y = 15
    a.z = 3
    a.w = 20
    var/datum/fld_box/b = new("B", 999, 10, 6, 6)
    b.n = 2

    CHECK_EQ(fld_op_bit_ord_all(a, b), 221)
    CHECK_EQ(a.x, 15)
    CHECK_EQ(a.b.x, 6)
    CHECK_EQ(a.y, 9)
    CHECK_EQ(a.z, 12)
    CHECK_EQ(a.w, 5)
    CHECK_EQ(b.x, 999)

    a.x = 4
    b.y = 3
    CHECK_EQ(fld_op_bit_val_ord(a, b), 7)
    CHECK_EQ(a.x, 7)

    fld_reset()
    CHECK_EQ(fld_op_bit_safe_all(null, b), null)
    CHECK_EQ(fld_op_bit_safe_val(null, b), null)
    CHECK_EQ(fld_rhs_calls, 0)

    var/datum/fld_box/sp = fld_mk_safe_pair(5, 15)
    sp.y = 15
    sp.z = 3
    sp.w = 20
    b.y = 10
    b.z = 6
    b.w = 6
    b.n = 2
    CHECK_EQ(fld_op_bit_safe_all(sp, b), 15)
    CHECK_EQ(sp.x, 15)
    CHECK_EQ(sp.b.x, 6)
    CHECK_EQ(sp.y, 9)
    CHECK_EQ(sp.z, 12)
    CHECK_EQ(sp.w, 5)
    CHECK_EQ(sp.b.b.x, 901)
    b.y = 5
    CHECK_EQ(fld_op_bit_safe_val(sp, b), 10)
    CHECK_EQ(sp.x, 10)
    CHECK_EQ(fld_rhs_calls, 2)

/proc/fld_test_unary_fields()
    var/datum/fld_box/oth = new("OTH", 801, 811, 821)
    var/datum/fld_box/a = fld_mk_chain(10, 10, 0)
    a.y = 20
    a.z = 30
    a.w = 40

    var/list/ures = fld_op_unary_inc_dec_ord(a, oth)
    CHECK_EQ(ures[1], 10)
    CHECK_EQ(ures[2], 21)
    CHECK_EQ(ures[3], 30)
    CHECK_EQ(ures[4], 39)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(a.y, 21)
    CHECK_EQ(a.z, 29)
    CHECK_EQ(a.w, 39)
    CHECK_EQ(oth.x, 801)

    a.b.x = 10
    CHECK_EQ(fld_op_unary_ab_post_sum(a), 21)
    CHECK_EQ(a.b.x, 11)
    a.b.x = 10
    CHECK_EQ(fld_op_unary_ab_pre_sum(a), 22)
    CHECK_EQ(a.b.x, 11)

    a = new("A", 7, 15)
    CHECK_EQ(fld_op_unary_colon(a), 714)
    CHECK_EQ(a.x, 8)
    CHECK_EQ(a.y, 14)

    a = new("A", 4, 9)
    CHECK_EQ(a.fld_m_unary_src(), 410)
    CHECK_EQ(a.x, 5)
    CHECK_EQ(a.y, 10)

    var/list/ll = list("a", "b")
    CHECK_EQ(fld_op_unary_list_len(ll), 22)
    CHECK_EQ(ll.len, 2)

    a = fld_mk_chain(5, 8, 0)
    a.y = 0
    a.z = 5
    var/list/uord = fld_op_unary_val_ord(a)
    CHECK_EQ(uord[1], -5)
    CHECK_EQ(uord[2], 1)
    CHECK_EQ(uord[3], 16777210)
    CHECK_EQ(uord[4], -8)

    var/list/usafe = fld_op_unary_val_safe(a)
    CHECK_EQ(usafe[1], -5)
    CHECK_EQ(usafe[2], 1)
    CHECK_EQ(usafe[3], 16777210)

    var/list/unull = fld_op_unary_val_safe(null)
    CHECK_EQ(unull[1], 0)
    CHECK_EQ(unull[2], 1)
    CHECK_EQ(unull[3], 16777215)

/datum/fld_source
    var/x
    var/y = 11
    var/static/st = 31
    var/const/k = 42
    var/datum/fld_source/child

/proc/fld_src_part_or_stmt(datum/fld_source/a, list/L, b)
    a.x ||= (b ? (null ? L.len : 2) : 3)
/proc/fld_src_part_or_val(datum/fld_source/a, list/L, b)
    return (a.x ||= (b ? (null ? L.len : 2) : 3))
/proc/fld_src_part_and_stmt(datum/fld_source/a, list/L, b)
    a.x &&= (0 ? L.len : b)

/proc/fld_test_rhs_static_const_scoped()
    var/datum/fld_source/a = new()
    var/list/L = list(55)
    a.x ||= a.st
    CHECK_EQ(a.x, 31)
    a.x = 0
    a.x ||= a.k
    CHECK_EQ(a.x, 42)
    a.x = 0
    a.x ||= a::st
    CHECK_EQ(a.x, 31)
    a.x = 0
    a.x ||= /datum/fld_source::st
    CHECK_EQ(a.x, 31)
    a.x = 0
    CHECK_EQ((a.x ||= L[1]), 55)
    CHECK_EQ(a.x, 55)
    a.x = 0
    CHECK_EQ((a.x ||= global.fld_gval), 300)
    CHECK_EQ(a.x, 300)
    a.x = 0
    CHECK_EQ((a.x ||= fld_gval), 300)
    CHECK_EQ(a.x, 300)
    CHECK_EQ(a.y, 11)

/proc/fld_test_rhs_issaved_initial()
    var/datum/fld_source/a = new()
    var/datum/fld_source/b = new()
    b.x = 900
    b.y = 77
    a.x = initial(b.y)
    CHECK_EQ(a.x, 11)
    a.x = 0
    a.x ||= issaved(a.y)
    CHECK_EQ(a.x, 1)
    CHECK_EQ((a.x &&= initial(b.y)), 11)
    CHECK_EQ(a.x, 11)
    a.x = 0
    a.x ||= initial(b.y)
    CHECK_EQ(a.x, 11)
    CHECK_EQ(b.x, 900)
    CHECK_EQ(b.y, 77)

/proc/fld_test_rhs_folded_source()
    var/datum/fld_source/a = new()
    var/datum/fld_source/b = new()
    var/list/L = list(10, 20, 30, 40)
    b.x = 900
    b.y = 77
    a.x = 5
    a.x &&= (0 && b.y)
    CHECK_EQ(a.x, 0)
    a.x = ""
    a.x ||= (0 && a.st)
    CHECK_EQ(a.x, 0)
    CHECK_EQ(a.st, 31)
    a.x = 5
    a.x &&= (0 && a.st)
    CHECK_EQ(a.x, 0)
    CHECK_EQ(a.st, 31)
    fld_src_part_or_stmt(a, L, 1)
    CHECK_EQ(a.x, 2)
    a.x = 0
    fld_src_part_or_stmt(a, L, 0)
    CHECK_EQ(a.x, 3)
    a.x = 0
    CHECK_EQ(fld_src_part_or_val(a, L, 1), 2)
    CHECK_EQ(a.x, 2)
    a.x = 0
    CHECK_EQ(fld_src_part_or_val(a, L, 0), 3)
    CHECK_EQ(a.x, 3)
    fld_src_part_and_stmt(a, L, 19)
    CHECK_EQ(a.x, 19)
    a.x = 0
    fld_src_part_and_stmt(a, L, 19)
    CHECK_EQ(a.x, 0)
    CHECK_EQ(b.x, 900)

/proc/fld_test_implicit_new()
    var/datum/fld_source/a = new()
    a.child ||= new
    CHECK_EQ(istype(a.child, /datum/fld_source), 1)
    var/datum/fld_source/kept = a.child
    a.child ||= new
    CHECK_EQ(a.child, kept)

#ifdef HAS_SAFE_NEW
/proc/fld_test_safe_implicit_new()
    var/datum/fld_source/s = new()
    var/datum/fld_source/r = (s?.child ||= new)
    CHECK_EQ(istype(s.child, /datum/fld_source), 1)
    CHECK_EQ(r, s.child)
    s?.child ||= new
    CHECK_EQ(s.child, r)
    var/datum/fld_source/na = null
    r = (na?.child ||= new)
    CHECK_EQ(r, null)
    na?.child ||= new
    CHECK_EQ(na, null)
#endif

/datum/fld_safe_plain
    var/x = 1

/proc/fld_stmt_safe_or_null(datum/fld_safe_plain/a)
    a?.x ||= 10

/proc/fld_stmt_safe_and_null(datum/fld_safe_plain/a)
    a?.x &&= 10

/proc/fld_test_safe_custom_or_null()
    var/datum/fld_safe_plain/a = null
    CHECK_CALL(fld_stmt_safe_or_null(a))
    CHECK_EQ(a, null)

/proc/fld_test_safe_custom_and_null()
    var/datum/fld_safe_plain/a = null
    CHECK_CALL(fld_stmt_safe_and_null(a))
    CHECK_EQ(a, null)

/proc/register_assignment()
    test("assignment/safe_custom_logical/null_or", /proc/fld_test_safe_custom_or_null, 2983416)
    test("assignment/safe_custom_logical/null_and", /proc/fld_test_safe_custom_and_null, 2983416)
    test("assignment/builtin/name_or", /proc/fld_test_cached_builtin_name_or, 2993743)
    test("assignment/builtin/name_or_bare", /proc/fld_test_cached_builtin_name_or_bare)
    test("assignment/builtin/name_and", /proc/fld_test_cached_builtin_name_and, 2993743)
    test("assignment/builtin/name_and_bare", /proc/fld_test_cached_builtin_name_and_bare)
    test("assignment/builtin/desc_tag_custom", /proc/fld_test_builtin_desc_tag_custom)
    test("assignment/builtin/world", /proc/fld_test_builtin_world)
    test("assignment/builtin/rhs_and_receivers", /proc/fld_test_builtin_rhs_and_receivers)
    test("assignment/builtin/followups", /proc/fld_test_builtin_followups)
    test("assignment/safe_builtin_logical/null", /proc/fld_test_safe_builtin_null, 2983416)
    test("assignment/safe_builtin_logical/target", /proc/fld_test_safe_builtin_logical)
    test("assignment/safe_builtin_logical/chain_null", /proc/fld_test_safe_chain_null)
    test("assignment/safe_builtin_logical/chain_target", /proc/fld_test_safe_chain_target)
    test("assignment/same_receiver_logical", /proc/fld_test_same_receiver_logical, 2993699)
    test("assignment/src_custom_logical", /proc/fld_test_src_custom_logical, 2993699)
    test("assignment/src_builtin_logical", /proc/fld_test_src_builtin_logical)
    test("assignment/untyped_colon_logical", /proc/fld_test_untyped_colon_logical)
    test("assignment/untyped_colon_logical/builtin", /proc/fld_test_untyped_colon_builtin)
    test("assignment/untyped_colon_logical/safe", /proc/fld_test_untyped_colon_safe)
    test("assignment/depth2_depth3_logical", /proc/fld_test_depth2_depth3_logical)
    test("assignment/safe_custom_and_chains", /proc/fld_test_safe_custom_and_chains, 2993673)
    test("assignment/call_arg_survival", /proc/fld_test_call_arg_survival)
    test("assignment/adjacent_reads_writes_cond", /proc/fld_test_adjacent_reads_writes_cond)
    test("assignment/truthiness_shortcircuit_null", /proc/fld_test_truthiness_shortcircuit_null)
    test("assignment/nested_ordinary_logical", /proc/fld_test_nested_ordinary_logical)
    test("assignment/nested_safe_logical", /proc/fld_test_nested_safe_logical)
    test("assignment/plain_and_assign_into", /proc/fld_test_plain_and_assign_into)
    test("assignment/compound_arith_fields", /proc/fld_test_compound_arith_fields, 2375652)
    test("assignment/compound_bitwise_fields", /proc/fld_test_compound_bitwise_fields)
    test("assignment/unary_fields", /proc/fld_test_unary_fields)
    test("assignment/rhs/static_const_scoped", /proc/fld_test_rhs_static_const_scoped)
    test("assignment/rhs/issaved_initial", /proc/fld_test_rhs_issaved_initial)
    test("assignment/rhs/folded_source", /proc/fld_test_rhs_folded_source)
    test("assignment/implicit_new", /proc/fld_test_implicit_new)
#ifdef HAS_SAFE_NEW
    test("assignment/safe_implicit_new", /proc/fld_test_safe_implicit_new)
#else
    skip("assignment/safe_implicit_new", "compiler rejects safe implicit new before 516.1673")
#endif
