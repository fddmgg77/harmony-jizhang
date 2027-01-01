# 分类标签功能 — 需求与验收 Checklist

> 本文件是实现的唯一依据。实现完成后必须逐条对照本文件检查。

## 一、已确认需求（用户拍板，不得擅自改动）

| 项 | 结论 |
|---|---|
| 交互形态 | 手动记账页的分类由文本框改为标签 chip 选择 |
| 默认选中 | 「餐饮」 |
| 默认显示数量 | 3 个，第 4 格为「加载全部」按钮 |
| 默认 3 个如何确定 | 按排序取前 3；「餐饮」固定排第一位 |
| 展开全部 | 半屏弹框（bindSheet），底部有「管理标签」入口 |
| 总数 <= 3 | 不显示「加载全部」 |
| 自由输入 | 不允许，只能从标签里选 |
| 预置标签 | 买菜、汽车、电动车、餐饮、购物、交通、通讯、AI、孩子、社交、住房（11 个）可改名、不可删 |
| 系统标签 | 「其他」固定最后，不可拖动、不可删除、不可改名 |
| 用户自建标签 | 可改名、可删除 |
| 改名影响 | 同步更新所有历史账目的 category |
| 删除影响 | 仅从列表移除，历史账目保留原文字，不做修改 |
| 颜色 | 自动分配色点（固定调色板循环），不可改 |
| 数量上限 | 不硬限制，超过 50 提示 |
| 收入账目 | 与支出共用同一套标签 |
| 拖动排序 | 支持；「其他」不可拖，固定最后 |
| 历史遗留分类 | 编辑老账目时分类不在列表中，单独显示并标记「已停用」 |

## 二、数据结构

```ts
export type CategoryTagKind = 'preset' | 'system' | 'custom';

export interface CategoryTag {
  id: string;
  name: string;
  color: string;
  kind: CategoryTagKind;
  order: number;
}
```

- 调色板 8 色循环：['#2457C5','#16845B','#B54708','#7A5AF8','#0E9384','#DC6803','#D92D20','#475467']
- 持久化：preferences，不新建数据库表
- ledger_entries.category 仍存字符串，历史数据零迁移

## 三、功能清单

### A. 存储层 services/CategoryTagStore.ets
- [ ] 首次初始化写入 11 预置 + 其他
- [ ] 预置顺序：餐饮、买菜、购物、汽车、电动车、交通、通讯、AI、孩子、社交、住房、其他
- [ ] loadTags() 按 order 排序返回
- [ ] addTag(name) 重名校验、自动分配色点、插到「其他」之前
- [ ] renameTag(id, newName) 系统标签拒绝；同步更新历史账目 category
- [ ] deleteTag(id) 仅 custom；不动历史账目
- [ ] reorderTags(ids) 系统标签强制排最后
- [ ] visibleTags() 返回前 3 个
- [ ] 数量 > 50 时提示

### B. 选择器 components/CategoryTagPicker.ets
- [ ] 横向 chip 行显示前 3 个
- [ ] 第 4 格「加载全部」
- [ ] 总数 <= 3 时不显示「加载全部」
- [ ] 选中态高亮
- [ ] 每个 chip 左侧色点
- [ ] 点击「加载全部」弹半屏弹框展示全部
- [ ] 弹框内点选后选中并关闭
- [ ] 弹框底部有「管理标签」入口
- [ ] 编辑老账目且分类不在列表 -> 最前单独显示 + 「已停用」
- [ ] 新建默认选中「餐饮」

### C. 管理页 pages/settings/TagManagePage.ets
- [ ] 列表：色点 + 名称 + 类型标记
- [ ] 新增（输入 + 重名校验）
- [ ] 改名
- [ ] 删除（仅 custom，二次确认）
- [ ] 拖动排序，「其他」不可拖且固定最后
- [ ] 预置无删除按钮，「其他」无删除/改名按钮

### D. 接入
- [ ] LedgerEditorView.ets 删除分类 inputField，换 CategoryTagPicker
- [ ] LedgerEditorPage.ets 新建时 formCategory 默认 '餐饮'
- [ ] SettingsView.ets 增加「标签管理」入口
- [ ] 路由注册同步

### E. 不动的部分
- [ ] 统计页自动跟随 category
- [ ] CSV 导出导入天然兼容
- [ ] 通知/OCR 的 defaultCategory 保持 '其他'

## 四、涉及文件

| 文件 | 类型 |
|---|---|
| entry/src/main/ets/services/CategoryTagStore.ets | 新增 |
| entry/src/main/ets/components/CategoryTagPicker.ets | 新增 |
| entry/src/main/ets/pages/settings/TagManagePage.ets | 新增 |
| entry/src/main/ets/pages/ledger/LedgerEditorView.ets | 修改 |
| entry/src/main/ets/pages/ledger/LedgerEditorPage.ets | 修改 |
| entry/src/main/ets/components/settings/SettingsView.ets | 修改 |
| entry/src/main/ets/data/LedgerRepository.ets | 修改（新增批量 renameCategory） |

## 五、验证方式

### 编译与安装
```powershell
$env:DEVECO_SDK_HOME='D:\tool\DevEco Studio\sdk'
$env:PATH='D:\tool\DevEco Studio\jbr\bin;D:\tool\DevEco Studio\tools\node;'+$env:PATH
cd d:\project\Trae\harmonyos-ledger\harmonyos-ledger-main
& 'D:\tool\DevEco Studio\tools\hvigor\bin\hvigorw.bat' --mode module -p product=default assembleHap --no-daemon
& 'D:\tool\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe' install -r '.\entry\build\default\outputs\default\harmonyledger.hap'
```

### 手机实测 10 步
1. [ ] 新建记账，分类区显示 餐饮/买菜/购物/加载全部
2. [ ] 默认选中餐饮
3. [ ] 点加载全部 -> 半屏弹框，共 12 项
4. [ ] 弹框底部「管理标签」可进入
5. [ ] 新增「宠物」后记账页可见
6. [ ] 拖动排序后默认 3 个随之变化
7. [ ] 买菜改名为食材，历史账目同步
8. [ ] 删除宠物，列表消失但历史账目仍显示宠物
9. [ ] 其他不可删/不可改名/不可拖动
10. [ ] 编辑分类已删除的旧账目显示「已停用」

## 六、验收记录

### 1. 代码级逐项核对（已完成）

| 检查项 | 结果 | 实现位置 / 备注 |
|---|---|---|
| A1 初始化 11 预置 + 其他 | 通过 | CategoryTagStore.createDefaultCategoryTags() |
| A2 预置顺序（餐饮第一、其他最后） | 通过 | PRESET_TAG_NAMES 顺序与需求一致，其他 order 排最后 |
| A3 按 order 排序返回 | 通过 | decodeCategoryTags() → normalizeCategoryTags() |
| A4 addTag 重名校验/色点/插在其他之前 | 通过 | addCategoryTag()，色点取调色板循环 |
| A5 renameTag 拒系统标签并同步历史账目 | 通过 | renameCategoryTag() 拒绝 system；TagManagePage → Index.renameCategory() → LedgerRepository.renameCategory() |
| A6 deleteTag 仅 custom、不动历史 | 通过 | deleteCategoryTag() 只移除标签，不触碰 ledger_entries |
| A7 reorderTags 系统标签强制最后 | 通过 | reorderCategoryTags() 末尾调用 normalizeCategoryTags() |
| A8 visibleTags 返回前 3 个 | 通过 | visibleCategoryTags() |
| A9 数量 > 50 提示 | 通过 | addTag 成功后按 MAX_TAG_COUNT 给出提示（不硬拦截） |
| B1 横向 chip 前 3 个 | 通过 | CategoryTagPicker.build() + tagChip() |
| B2 第 4 格「加载全部」 | 通过 | moreChip() |
| B3 总数 <= 3 不显示「加载全部」 | 通过 | build() 内 tags.length > VISIBLE_TAG_COUNT 判断 |
| B4 选中态高亮 | 通过 | 选中态深蓝底白字白点 |
| B5 chip 左侧色点 | 通过 | Circle().fill(tag.color) |
| B6 「加载全部」半屏弹框 | 通过 | bindSheet 高 420vp + dragBar |
| B7 弹框内点选后选中并关闭 | 通过 | GridItem onClick 内 select + sheetVisible=false |
| B8 弹框底部「管理标签」入口 | 通过 | allTagsSheet() 底部按钮 → onOpenTagManage |
| B9 老账目分类不在列表显示「已停用」 | 通过 | legacyTagName() 单独一行 + 「已停用」标记 |
| B10 新建默认选中餐饮 | 通过 | LedgerEditorPage.applyDefaultCategory() 按预设 id 取当前名称（改名后仍正确） |
| C1 列表含色点/名称/类型标记 | 通过 | TagManagePage.tagRow()，预置/自建标记 |
| C2 新增 + 重名校验 | 通过 | 顶部输入框 + addCategoryTag() 校验 |
| C3 改名 | 通过 | 行内编辑态 + commitRename() |
| C4 删除仅 custom + 二次确认 | 通过 | removeTag() 弹确认框，仅自建标签显示删除按钮 |
| C5 拖动排序，其他不可拖且固定最后 | 通过 | List.editMode(true)+onItemDragStart/onItemDrop；「其他」不在可拖列表内，单独固定展示 |
| C6 预置无删除按钮、其他无改名/删除 | 通过 | tagRow() 按 kind 分支渲染按钮 |
| D1 编辑页换标签选择器 | 通过 | LedgerEditorView 删除「分类」输入框，改为 CategoryTagPicker |
| D2 新建默认分类餐饮 | 通过 | LedgerEditorPage.formCategory 初值与会话重置均为 DEFAULT_TAG_NAME，并异步校正为标签当前名称 |
| D3 设置页「标签管理」入口 | 通过 | SettingsView「分类标签」卡片 → LedgerSettingsPage → LedgerTabPage → Index 覆盖层 |
| D4 路由同步 | 通过 | 本项目未用 router，沿用 screen 状态机 + Index 覆盖层（与信用卡历史页一致），无需注册 |
| E1 统计页跟随 category | 通过 | 未改动统计逻辑，按 category 字符串聚合 |
| E2 CSV 导出导入兼容 | 通过 | 未改动 CSV 逻辑，category 仍为字符串 |
| E3 通知/OCR 默认分类仍为「其他」 | 通过 | 未改动 OcrImportPage / NotificationRuleEngine 的 defaultCategory |
| 编译 | 通过 | hvigorw assembleHap BUILD SUCCESSFUL |

### 2. 核对中发现并已修复的遗漏

| 遗漏 | 处理 |
|---|---|
| 把「餐饮」标签改名后，新建账目默认值仍为硬编码「餐饮」，会显示成「已停用」 | 新增 defaultCategoryName()，按预设标签 id 取当前名称；LedgerEditorPage 新建会话时异步校正默认分类 |
| 自建标签 id 仅用毫秒时间戳，连续两次新增可能撞 id | 追加随机后缀 |
| 拖动排序后提示「已保存」但列表顺序不变 | reorderCategoryTags() 排完未重写 order，被 normalizeCategoryTags() 按旧 order 排回；已在排序后重写 order |
| 选中项不在前 3 个时，chip 行看不到当前分类 | chipTags() 在选中项不在前 3 时用它替换最后一格 |
| 「餐饮」原本允许拖走，与「固定排第一位」不符 | 改为与「其他」对称：固定第一位、不可拖动、不可删除，管理页单独固定在顶部展示 |

### 3. 手机实测（待设备连接后执行）

设备：Mate 60 (ALN-AL80)，HarmonyOS 7.0 / API 26，真机实测。

| 步骤 | 结果 | 实测说明 |
|---|---|---|
| 1 分类区显示 餐饮/买菜/购物/加载全部 | 通过 | 餐饮恒在第一位 |
| 2 默认选中餐饮 | 通过 | 深蓝选中态 |
| 3 点加载全部 → 半屏弹框 | 通过 | 初始 12 项；新增宠物后 13 项 |
| 4 弹框底部「管理标签」可进入 | 通过 | 进入后返回仍保留编辑页内容 |
| 5 新增「宠物」后记账页可见 | 通过 | 管理页插入「其他」之前，弹框内可见 |
| 6 拖动排序后默认 3 个变化 | 通过 | 拖「买菜」上移后 chip 行同步变化；修 bug 前后对比确认 |
| 7 买菜改名食材，历史账目同步 | 通过 | 两笔历史账目分类同步变为「食材」，测试后已改回「买菜」 |
| 8 删除宠物，列表消失但历史账目保留 | 通过 | 提示「历史账目保持不变」，首页该账目仍显示「宠物」 |
| 9 其他不可删/不可改名/不可拖动 | 通过 | 「其他」行无任何按钮且不在可拖列表内；「餐饮」同样固定首位 |
| 10 编辑分类已删除的旧账目显示「已停用」 | 通过 | 单独一行「宠物 已停用」并高亮当前分类 |

测试期间创建的「宠物测试」账目与「宠物」标签已清理，标签顺序已恢复为 餐饮/买菜/购物。
