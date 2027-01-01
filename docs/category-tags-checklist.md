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

| 检查项 | 结果 | 备注 |
|---|---|---|
| A 存储层 9 项 | 待验证 | |
| B 选择器 10 项 | 待验证 | |
| C 管理页 6 项 | 待验证 | |
| D 接入 4 项 | 待验证 | |
| 编译通过 | 待验证 | |
| 手机实测 10 步 | 待验证 | |
