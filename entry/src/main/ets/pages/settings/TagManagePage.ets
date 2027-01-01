import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppTheme } from '../../model/AppTheme';
import { PageHeader } from '../../components/PageHeader';
import {
  CategoryTag,
  MAX_TAG_COUNT,
  PINNED_TAG_ID,
  addCategoryTag,
  deleteCategoryTag,
  loadCategoryTags,
  renameCategoryTag,
  pinnedCategoryTag,
  reorderCategoryTags,
  saveCategoryTags
} from '../../services/CategoryTagStore';

/**
 * 标签管理：新增加、改名、删除自建标签，拖动调整顺序并自动把「其他」固定在最后。
 */
@Component
export struct TagManagePage {
  onBack: () => void = () => {};
  onRenameCategory: (previousName: string, nextName: string) => Promise<void> =
    (_previousName: string, _nextName: string) => Promise.resolve();

  @State private tags: CategoryTag[] = [];
  @State private newTagName: string = '';
  @State private editingId: string = '';
  @State private editingName: string = '';
  @State private message: string = '';
  @State private busy: boolean = false;
  @State private draggingIndex: number = -1;

  aboutToAppear(): void {
    void this.reload();
  }

  private async reload(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.Context;
      this.tags = await loadCategoryTags(context);
    } catch (error) {
      this.message = '读取标签失败：' + (error as BusinessError).message;
    }
  }

  /** 可拖动的标签（「餐饮」固定第一位、「其他」固定最后，均单独展示） */
  private draggableTags(): CategoryTag[] {
    const result: CategoryTag[] = [];
    this.tags.forEach((tag: CategoryTag) => {
      if (tag.kind !== 'system' && tag.id !== PINNED_TAG_ID) {
        result.push(tag);
      }
    });
    return result;
  }

  private pinnedTag(): CategoryTag | undefined {
    return pinnedCategoryTag(this.tags);
  }

  private pinnedTagName(): string {
    const tag = this.pinnedTag();
    return tag === undefined ? '餐饮' : tag.name;
  }

  private systemTag(): CategoryTag | undefined {
    for (const tag of this.tags) {
      if (tag.kind === 'system') {
        return tag;
      }
    }
    return undefined;
  }

  private async persist(tags: CategoryTag[]): Promise<boolean> {
    try {
      const context = this.getUIContext().getHostContext() as common.Context;
      await saveCategoryTags(context, tags);
      this.tags = tags;
      return true;
    } catch (error) {
      this.message = '保存标签失败：' + (error as BusinessError).message;
      return false;
    }
  }

  private async addTag(): Promise<void> {
    if (this.busy) {
      return;
    }
    const result = addCategoryTag(this.tags, this.newTagName);
    if (result.error.length > 0) {
      this.message = result.error;
      return;
    }
    this.busy = true;
    const saved = await this.persist(result.tags);
    this.busy = false;
    if (!saved) {
      return;
    }
    this.newTagName = '';
    this.message = result.tags.length > MAX_TAG_COUNT ?
      '已新增，标签数量偏多（' + result.tags.length + ' 个），建议精简后更易选择' : '已新增标签';
  }

  private startRename(tag: CategoryTag): void {
    if (this.busy) {
      return;
    }
    this.editingId = tag.id;
    this.editingName = tag.name;
    this.message = '';
  }

  private async commitRename(tag: CategoryTag): Promise<void> {
    if (this.busy) {
      return;
    }
    const result = renameCategoryTag(this.tags, tag.id, this.editingName);
    if (result.error.length > 0) {
      this.message = result.error;
      return;
    }
    const nextName = this.editingName.trim();
    if (result.previousName === nextName) {
      this.editingId = '';
      return;
    }
    this.busy = true;
    try {
      const saved = await this.persist(result.tags);
      if (!saved) {
        return;
      }
      await this.onRenameCategory(result.previousName, nextName);
      this.editingId = '';
      this.message = '已改名为「' + nextName + '」，历史账目同步更新';
    } catch (error) {
      this.message = '改名失败：' + (error as BusinessError).message;
    } finally {
      this.busy = false;
    }
  }

  private async removeTag(tag: CategoryTag): Promise<void> {
    if (this.busy) {
      return;
    }
    const response = await this.getUIContext().getPromptAction().showDialog({
      title: '删除标签',
      message: '确认删除「' + tag.name + '」？已记录的历史账目会保留原分类文字，不做修改。',
      buttons: [{ text: '取消', color: '#52606D' }, { text: '删除', color: '#B42318' }]
    });
    if (response.index !== 1) {
      return;
    }
    const result = deleteCategoryTag(this.tags, tag.id);
    if (result.error.length > 0) {
      this.message = result.error;
      return;
    }
    this.busy = true;
    const saved = await this.persist(result.tags);
    this.busy = false;
    if (saved) {
      this.message = '已删除「' + tag.name + '」，历史账目保持不变';
    }
  }

  private async handleDrop(fromIndex: number, toIndex: number, isSuccess: boolean): Promise<void> {
    if (!isSuccess || fromIndex < 0 || toIndex < 0 || fromIndex === toIndex) {
      return;
    }
    const draggable = this.draggableTags();
    if (fromIndex >= draggable.length || toIndex >= draggable.length) {
      return;
    }
    const moved = draggable.splice(fromIndex, 1)[0];
    draggable.splice(toIndex, 0, moved);
    const orderedIds: string[] = [];
    draggable.forEach((tag: CategoryTag) => orderedIds.push(tag.id));
    const reordered = reorderCategoryTags(this.tags, orderedIds);
    this.busy = true;
    const saved = await this.persist(reordered);
    this.busy = false;
    if (saved) {
      this.message = '排序已保存，编辑页默认展示的标签随之变化';
    }
  }

  build() {
    Column() {
      PageHeader({
        title: '标签管理',
        onBack: () => this.onBack()
      });
      Column({ space: 10 }) {
        Text('拖动标签可调整顺序，编辑页默认展示前 3 个。「餐饮」固定第一位、「其他」固定最后，预置标签可改名不可删除。')
          .fontSize(12)
          .fontColor(AppTheme.textSecondary);
        Row({ space: 8 }) {
          TextInput({ text: this.newTagName, placeholder: '新增标签名称' })
            .layoutWeight(1)
            .fontSize(15)
            .height(40)
            .backgroundColor(AppTheme.surfaceCard)
            .borderRadius(AppTheme.buttonRadius)
            .enabled(!this.busy)
            .onChange((value: string) => {
              this.newTagName = value;
              this.message = '';
            });
          Button('添加')
            .height(40)
            .fontSize(15)
            .backgroundColor(AppTheme.brandPrimary)
            .fontColor('#FFFFFF')
            .borderRadius(AppTheme.buttonRadius)
            .enabled(!this.busy)
            .onClick(() => {
              void this.addTag();
            });
        }
        .width('100%');
        if (this.message.length > 0) {
          Text(this.message)
            .fontSize(12)
            .fontColor(AppTheme.textSecondary);
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 18, right: 18, top: 4, bottom: 10 });

      if (this.pinnedTag() !== undefined) {
        Column({ space: 6 }) {
          this.tagRow(this.pinnedTag() as CategoryTag);
          Text('「' + this.pinnedTagName() + '」固定第一位，不可拖动、不可删除。')
            .width('100%')
            .fontSize(11)
            .fontColor(AppTheme.textMuted);
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 18, right: 18, bottom: 8 });
      }

      List({ space: 8 }) {
        ForEach(this.draggableTags(), (tag: CategoryTag) => {
          ListItem() {
            this.tagRow(tag);
          }
        }, (tag: CategoryTag) => tag.id + tag.name);
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 18, right: 18 })
      .editMode(true)
      .onItemDragStart((event: ItemDragInfo, itemIndex: number) => {
        this.draggingIndex = itemIndex;
        return this.dragPreviewView(itemIndex);
      })
      .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean) => {
        this.draggingIndex = -1;
        void this.handleDrop(itemIndex, insertIndex, isSuccess);
      });

      if (this.systemTag() !== undefined) {
        Column({ space: 6 }) {
          Row({ space: 8 }) {
            Circle({ width: 8, height: 8 })
              .fill(this.systemTagColor());
            Text(this.systemTagName())
              .fontSize(15)
              .fontColor(AppTheme.textBody)
              .layoutWeight(1);
            Text('固定最后')
              .fontSize(11)
              .fontColor(AppTheme.textMuted);
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 12, bottom: 12 })
          .backgroundColor(AppTheme.surfaceCard)
          .borderRadius(AppTheme.cardRadius);
          Text('「' + this.systemTagName() + '」不可改名、不可删除、不可拖动。')
            .fontSize(12)
            .fontColor(AppTheme.textMuted);
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 18, right: 18, top: 8, bottom: 18 });
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.pageBackground);
  }

  private systemTagName(): string {
    const tag = this.systemTag();
    return tag === undefined ? '其他' : tag.name;
  }

  private systemTagColor(): string {
    const tag = this.systemTag();
    return tag === undefined ? '#98A2B3' : tag.color;
  }

  @Builder
  private dragPreviewView(index: number) {
    Row({ space: 8 }) {
      Circle({ width: 8, height: 8 })
        .fill(AppTheme.brandPrimary);
      Text(this.draggableTags().length > index ? this.draggableTags()[index].name : '')
        .fontSize(15)
        .fontColor(AppTheme.textBody);
    }
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .backgroundColor(AppTheme.brandPrimarySoft)
    .borderRadius(AppTheme.cardRadius);
  }

  @Builder
  private tagRow(tag: CategoryTag) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Circle({ width: 8, height: 8 })
          .fill(tag.color);
        if (this.editingId === tag.id) {
          TextInput({ text: this.editingName, placeholder: '标签名称' })
            .layoutWeight(1)
            .fontSize(15)
            .height(36)
            .backgroundColor(AppTheme.pageBackground)
            .borderRadius(8)
            .onChange((value: string) => {
              this.editingName = value;
            });
        } else {
          Text(tag.name)
            .fontSize(15)
            .fontColor(AppTheme.textBody)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          Text(tag.kind === 'preset' ? '预置' : '自建')
            .fontSize(11)
            .fontColor(AppTheme.textMuted);
        }
      }
      .width('100%');

      Row({ space: 8 }) {
        Blank();
        if (this.editingId === tag.id) {
          Button('取消')
            .fontSize(13)
            .height(32)
            .backgroundColor(AppTheme.surfaceCard)
            .fontColor(AppTheme.textBody)
            .borderRadius(8)
            .onClick(() => {
              this.editingId = '';
            });
          Button('保存')
            .fontSize(13)
            .height(32)
            .backgroundColor(AppTheme.brandPrimary)
            .fontColor('#FFFFFF')
            .borderRadius(8)
            .enabled(!this.busy)
            .onClick(() => {
              void this.commitRename(tag);
            });
        } else {
          Button('改名')
            .fontSize(13)
            .height(32)
            .backgroundColor(AppTheme.brandPrimarySoft)
            .fontColor(AppTheme.brandText)
            .borderRadius(8)
            .enabled(!this.busy)
            .onClick(() => this.startRename(tag));
          if (tag.kind === 'custom') {
            Button('删除')
              .fontSize(13)
              .height(32)
              .backgroundColor('#FEE4E2')
              .fontColor('#B42318')
              .borderRadius(8)
              .enabled(!this.busy)
              .onClick(() => {
                void this.removeTag(tag);
              });
          }
        }
      }
      .width('100%');
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 10 })
    .backgroundColor(AppTheme.surfaceCard)
    .borderRadius(AppTheme.cardRadius)
    .opacity(this.draggingIndex >= 0 ? 0.95 : 1);
  }
}
