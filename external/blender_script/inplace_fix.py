# Blender 3.x/4.x
# その場ループ化（二段階スナップショット方式）＋ コンソール出力
# 修正: suffix誤認対策 → 候補全探索して「兄弟アクション数が最大の分割」を採用
#       （"melee_rune" / "melee_runw" 問題を解決）

import bpy
from mathutils import Vector

DIRS8_LIST = ["ne","nw","se","sw","n","e","s","w"]  # 候補
DIRS8_SET  = set(DIRS8_LIST)

# ---------- ログ ----------
def log(msg: str):
    print(msg)
    try:
        bpy.ops.console.scrollback_append(text=str(msg), type='OUTPUT')
    except Exception:
        pass

# ---------- コア：1本のActionを開始位置固定でin-place化（二段階） ----------
def _inplace_for_action_two_pass(
    arm,
    act,
    clear_object_location_keys=True,
    mute_nla_temporarily=True,
    mute_constraints_temporarily=True,
    linear_interpolation=True,
    handle_vector=True,
    add_cycles=False,
):
    # ルート（親なしの先頭）
    roots = [b.name for b in arm.data.bones if b.parent is None]
    if not roots:
        log("  [SKIP] root bone not found")
        return False
    root_name = roots[0]
    pbone = arm.pose.bones[root_name]

    fr0, fr1 = act.frame_range
    start_f = int(round(fr0))
    end_f   = int(round(fr1))
    if end_f <= start_f:
        log(f"  [SKIP] {act.name}: invalid frame range {start_f}-{end_f}")
        return False

    scene = bpy.context.scene
    dg    = bpy.context.evaluated_depsgraph_get()

    # Poseモード＆このアクションを明示的にアクティブ
    if bpy.context.object != arm:
        bpy.context.view_layer.objects.active = arm
    if arm.mode != 'POSE':
        bpy.ops.object.mode_set(mode='POSE')
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act

    # ---------- 0) 改変前スナップショット（ワールド座標で距離表示） ----------
    frames = list(range(start_f, end_f + 1))
    posW_pre = []
    for fr in frames:
        scene.frame_set(fr); dg.update()
        posW_pre.append((arm.matrix_world @ pbone.matrix).to_translation())

    pure_vec_pre = posW_pre[-1] - posW_pre[0]
    path_len_pre = sum((posW_pre[i] - posW_pre[i-1]).length for i in range(1, len(posW_pre)))
    log(f"  🔎[pre] 純移動(開始→終了): {tuple(round(c,6) for c in pure_vec_pre)} / |純|={pure_vec_pre.length:.6f} m")
    log(f"  🔎[pre] 総移動距離(経路長): {path_len_pre:.6f} m")

    # ---------- 1) 改変用の環境準備 ----------
    nla_states = []
    if mute_nla_temporarily and arm.animation_data:
        for tr in arm.animation_data.nla_tracks:
            nla_states.append((tr, tr.mute))
            tr.mute = True
    cons_states = []
    if mute_constraints_temporarily:
        for pb in arm.pose.bones:
            for c in pb.constraints:
                cons_states.append((c, c.mute))
                c.mute = True

    # Object location FCurve を削除（見かけの移動対策）
    if clear_object_location_keys and act.fcurves:
        for fc in list(act.fcurves):
            if fc.data_path == "location" and fc.array_index in (0,1,2):
                act.fcurves.remove(fc)

    # root location FCurve をクリーンに
    path_loc = f'pose.bones["{root_name}"].location'
    for fc in list(act.fcurves):
        if fc.data_path == path_loc and fc.array_index in (0,1,2):
            act.fcurves.remove(fc)

    # ---------- 2) 改変用スナップショット（アーマチュア空間） ----------
    posA = []
    rinv = []
    scene.frame_set(start_f); dg.update()
    anchorA = pbone.matrix.translation.copy()

    for fr in frames:
        scene.frame_set(fr); dg.update()
        M = pbone.matrix
        posA.append(M.translation.copy())                 # armature-space
        rinv.append(M.to_3x3().normalized().inverted())   # for local conversion

    # ---------- 3) 書き込み（開始位置固定） ----------
    total_keys = 0
    for i, fr in enumerate(frames):
        deltaA = posA[i] - anchorA          # 開始からのズレ(armature-space)
        dL = rinv[i] @ deltaA               # bone-local へ変換
        pbone.location = Vector((0.0, 0.0, 0.0)) - dL
        pbone.keyframe_insert(data_path="location", frame=fr, group=root_name)
        total_keys += 1

    # 補間・ハンドル・ループ
    for fc in act.fcurves:
        if fc.data_path == path_loc and fc.array_index in (0,1,2):
            for kp in fc.keyframe_points:
                if linear_interpolation:
                    kp.interpolation = 'LINEAR'
                if handle_vector:
                    kp.handle_left_type = 'VECTOR'
                    kp.handle_right_type = 'VECTOR'
            if add_cycles and all(m.type != 'CYCLES' for m in fc.modifiers):
                m = fc.modifiers.new(type='CYCLES')
                m.mode_before = 'REPEAT'
                m.mode_after  = 'REPEAT'

    # ミュート復帰
    for tr, m in nla_states:
        tr.mute = m
    for c, m in cons_states:
        c.mute = m

    # ---------- 4) 参考：改変後の見かけ移動 ----------
    posW_post = []
    for fr in frames:
        scene.frame_set(fr); dg.update()
        posW_post.append((arm.matrix_world @ pbone.matrix).to_translation())
    pure_vec_post = posW_post[-1] - posW_post[0]
    path_len_post = sum((posW_post[i] - posW_post[i-1]).length for i in range(1, len(posW_post)))

    log(f"  ✅ done: {act.name}  frames={start_f}-{end_f}  keys={total_keys}")
    log(f"  🔁[post] 純移動(開始→終了): {tuple(round(c,6) for c in pure_vec_post)} / |純|={pure_vec_post.length:.6f} m")
    log(f"  🔁[post] 総移動距離(経路長): {path_len_post:.6f} m")
    return True

# ---------- suffix切り出し（候補全探索→兄弟数最大を採用） ----------
def split_base_and_dir_best(name: str, all_names: set[str]):
    """
    name の末尾が dir∈DIRS8_SET になる全候補を作り、
    base = name[:-len(dir)] ごとに「兄弟(base+他dir)が何個あるか」をスコア化。
    最もスコアの高い (base, dir) を採用（スコア>=1が条件）。なければ (None, None)。
    """
    low = name.lower()
    best = (None, None, -1)  # (base, dir, score)

    for d in DIRS8_LIST:
        if not low.endswith(d):
            continue
        base = name[:-len(d)]
        # 兄弟を数える
        score = 0
        for od in DIRS8_LIST:
            if od == d:
                continue
            if (base + od) in all_names:
                score += 1
        if score > best[2]:
            best = (base, d, score)

    if best[2] >= 1:
        return best[0], best[1]
    return (None, None)

# ---------- 公開：アクティブアクション（単体） ----------
def inplace_fix_action_two_pass():
    arm = bpy.context.active_object
    if not arm or arm.type != 'ARMATURE':
        log("❌ アーマチュアをアクティブにしてから実行してね。")
        return
    act = getattr(getattr(arm, "animation_data", None), "action", None)
    if act is None:
        log("❌ アクティブなアクションが無いよ。")
        return
    log(f"[single] arm={arm.name}  action={act.name}")
    _inplace_for_action_two_pass(arm, act)

# ---------- 公開：方位suffixフルセット(8方向)に一括適用 ----------
def inplace_fix_all_direction_sets(require_full_set=True, dry_run=False):
    """
    すべての Action を走査し、末尾が方位 suffix のものを base ごとにグループ化。
    - 候補全探索＋兄弟数最大スコアで分割を決定（誤認防止）
    - require_full_set=True: 8方向が全部揃っている base にのみ適用
    - dry_run=True: 実行せず構成だけ表示
    """
    arm = bpy.context.active_object
    if not arm or arm.type != 'ARMATURE':
        log("❌ アーマチュアをアクティブにしてから実行してね。")
        return

    all_names = {a.name for a in bpy.data.actions}

    # base -> {dir: Action}
    groups = {}
    for act in bpy.data.actions:
        base, d = split_base_and_dir_best(act.name, all_names)
        if base is None or d not in DIRS8_SET:
            continue
        groups.setdefault(base, {})[d] = act

    if not groups:
        log("⚠️ 方位suffixアクションの有効なグループが見つからないよ。")
        return

    log(f"[scan] valid direction groups: {len(groups)}")
    total_done = 0
    for base, dmap in groups.items():
        dirs_found = set(dmap.keys())
        missing = sorted(DIRS8_SET - dirs_found)
        if require_full_set and missing:
            log(f"  [skip] '{base}*' missing {missing}")
            continue

        avail = " ".join(sorted(dirs_found, key=lambda x: ("nesw".find(x) if len(x)==1 else 10, x)))
        log(f"  [group] '{base}*' dirs= {avail}")
        if dry_run:
            continue

        # 8方向の順で処理（存在しているものだけ）
        for d in ("n","ne","e","se","s","sw","w","nw"):
            act = dmap.get(d)
            if act is None:
                continue
            _inplace_for_action_two_pass(arm, act)
            total_done += 1

    if dry_run:
        log("👀 dry-run 完了（変更なし）")
    else:
        log(f"✅ 一括適用 完了（処理アクション数: {total_done})")

# -------- 実行例 --------
# 単体:
# inplace_fix_action_two_pass()

# 8方向フルセットが揃っている base だけ実行:
# inplace_fix_all_direction_sets(require_full_set=True, dry_run=False)

# まずは構成だけ確認:
# inplace_fix_all_direction_sets(require_full_set=True, dry_run=True)

inplace_fix_all_direction_sets(require_full_set=True, dry_run=False)
