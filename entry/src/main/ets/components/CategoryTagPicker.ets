import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppTheme } from '../model/AppTheme';
import {
  CategoryTag,
  VISIBLE_TAG_COUNT,
  loadCategoryTags,
  visibleCategoryTags
} from '../services/CategoryTagStore';

/**
 * 分类标签选择器：默认展示前 3 个标签，第 4 格为「加载全部」，
 * 点击后在半屏弹框中展示全部标签，弹框底部提供「管理标签」入口。
 */
@Component
export struct CategoryTagPicker {
  @Prop @Watch('onSelectedChanged') selected: string = '';
  @Prop disabled: boolean = false;
  @Watch('onTagRevisionChanged')
  @Prop tagRevision: number = 0;
  onChange: (name: string) => void = (_name: string) => {};
  onOpenTagManage: () => void = () => {};

  @State private tags: CategoryTag[] = [];
  @State private sheetVisible: boolean = false;
  @State private loadError: string = '';
  /** 组件内部选中态：点击后立即高亮，不必等父组件回传 */
  @State private current: string = '';
  private lastPickAt: number = 0;

  aboutToAppear(): void {
    this.current = this.selected;
    void this.reloadTags();
  }

  private onSelectedChanged(): void {
    this.current = this.selected;
  }

  private onTagRevisionChanged(): void {
    void this.reloadTags();
  }

  private async reloadTags(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.Context;
      this.tags = await loadCategoryTags(context);
      this.loadError = '';
    } catch (error) {
      this.loadError = '加载标签失败：' + (error as BusinessError).message;
    }
  }

  /** chip 行展示的标签：默认前 3 个；选中项不在其中时用它替换最后一格，避免看不到当前分类 */
  private chipTags(): CategoryTag[] {
    const baseTags = visibleCategoryTags(this.tags);
    if (this.current.length === 0 || this.legacyTagName().length > 0) {
      return baseTags;
    }
    let selectedVisible: boolean = false;
    baseTags.forEach((tag: CategoryTag) => {
      if (tag.name === this.current) {
        selectedVisible = true;
      }
    });
    if (selectedVisible) {
      return baseTags;
    }
    let selectedTag: CategoryTag | undefined = undefined;
    this.tags.forEach((tag: CategoryTag) => {
      if (tag.name === this.current) {
        selectedTag = tag;
      }
    });
    if (selectedTag === undefined) {
      return baseTags;
    }
    const result: CategoryTag[] = [];
    for (let index = 0; index < baseTags.length && index < VISIBLE_TAG_COUNT - 1; index++) {
      result.push(baseTags[index]);
    }
    result.push(selectedTag);
    return result;
  }

  /** 编辑历史账目时，原分类可能已不在标签列表中，需要单独标记 */
  private legacyTagName(): string {
    if (this.current.length === 0) {
      return '';
    }
    let matched: boolean = false;
    this.tags.forEach((tag: CategoryTag) => {
      if (tag.name === this.current) {
        matched = true;
      }
    });
    return matched ? '' : this.current;
  }

  private select(name: string): void {
    if (this.disabled || name.length === 0 || name === this.current) {
      return;
    }
    // chip 会因选中态变化而重建，重建瞬间可能重放一次点击，这里忽略紧邻的重复选择
    const now: number = Date.now();
    if (now - this.lastPickAt < 300) {
      return;
    }
    this.lastPickAt = now;
    this.current = name;
    this.onChange(name);
  }

  build() {
    Column({ space: 8 }) {
      Text('分类')
        .fontSize(14)
        .fontColor(AppTheme.textSecondary);
      if (this.loadError.length > 0) {
        Text(this.loadError)
          .fontSize(12)
          .fontColor(AppTheme.expense);
      }
      if (this.legacyTagName().length > 0) {
        Row({ space: 6 }) {
          Circle({ width: 8, height: 8 })
            .fill('#98A2B3');
          Text(this.legacyTagName())
            .fontSize(14)
            .fontColor(AppTheme.textBody)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          Text('已停用')
            .fontSize(11)
            .fontColor(AppTheme.expense)
            .padding({ left: 6, right: 6, top: 1, bottom: 1 })
            .backgroundColor('#FEE4E2')
            .borderRadius(6);
          Blank();
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(AppTheme.brandPrimarySoft)
        .borderRadius(18)
        .border({ width: 1, color: AppTheme.brandPrimary });
      }
      Row({ space: 8 }) {
        // 按索引渲染固定 3 格：避免 ForEach 因选中态变化重建时重放点击事件
        this.chipAt(0);
        this.chipAt(1);
        this.chipAt(2);
        if (this.tags.length > VISIBLE_TAG_COUNT) {
          this.moreChip();
        }
      }
      .width('100%');
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .bindSheet($$this.sheetVisible, this.allTagsSheet(), {
      height: 360,
      dragBar: true,
      showClose: true,
      backgroundColor: AppTheme.pageBackground,
      onDisappear: () => {
        this.sheetVisible = false;
      }
    });
  }

  @Builder
  private chipAt(index: number) {
    if (index < this.chipTags().length) {
      Row({ space: 5 }) {
        Circle({ width: 7, height: 7 })
          .fill(this.chipTags()[index].name === this.current ? '#FFFFFF' : this.chipTags()[index].color);
        Text(this.chipTags()[index].name)
          .fontSize(14)
          .fontColor(this.chipTags()[index].name === this.current ? '#FFFFFF' : AppTheme.textBody)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.Center);
      }
      .layoutWeight(1)
      .height(36)
      .padding({ left: 6, right: 6 })
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.chipTags()[index].name === this.current ? AppTheme.brandPrimary : AppTheme.surfaceCard)
      .borderRadius(18)
      .border({
        width: 1,
        color: this.chipTags()[index].name === this.current ? AppTheme.brandPrimary : AppTheme.borderSubtle
      })
      .enabled(!this.disabled)
      .onClick(() => this.select(this.chipTags()[index].name));
    }
  }

  @Builder
  private moreChip() {
    Row() {
      Text('加载全部')
        .fontSize(13)
        .fontColor(AppTheme.brandText)
        .maxLines(1);
    }
    .layoutWeight(1)
    .height(36)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(AppTheme.brandPrimarySoft)
    .borderRadius(18)
    .enabled(!this.disabled)
    .onClick(() => {
      this.sheetVisible = true;
    });
  }

  @Builder
  private allTagsSheet() {
    Column({ space: 12 }) {
      Text('选择分类')
        .width('100%')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.textPrimary);
      Grid() {
        ForEach(this.tags, (tag: CategoryTag) => {
          GridItem() {
            Row({ space: 5 }) {
              Circle({ width: 7, height: 7 })
                .fill(this.current === tag.name ? '#FFFFFF' : tag.color);
              Text(tag.name)
                .fontSize(14)
                .fontColor(this.current === tag.name ? '#FFFFFF' : AppTheme.textBody)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
                .textAlign(TextAlign.Center);
            }
            .width('100%')
            .height(40)
            .padding({ left: 6, right: 6 })
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.current === tag.name ? AppTheme.brandPrimary : AppTheme.surfaceCard)
            .borderRadius(20)
            .border({
              width: 1,
              color: this.current === tag.name ? AppTheme.brandPrimary : AppTheme.borderSubtle
            })
            .enabled(!this.disabled)
            .onClick(() => {
              this.select(tag.name);
              this.sheetVisible = false;
            });
          }
        }, (tag: CategoryTag) => tag.id + tag.name + (this.current === tag.name ? '-on' : '-off'));
      }
      .width('100%')
      .layoutWeight(1)
      .columnsTemplate('1fr 1fr 1fr')
      .columnsGap(8)
      .rowsGap(8);
      Button('管理标签')
        .width('100%')
        .backgroundColor(AppTheme.brandPrimarySoft)
        .fontColor(AppTheme.brandText)
        .borderRadius(AppTheme.buttonRadius)
        .onClick(() => {
          this.sheetVisible = false;
          this.onOpenTagManage();
        });
    }
    .width('100%')
    .height('100%')
    .padding({ left: 18, right: 18, top: 8, bottom: 18 })
    .alignItems(HorizontalAlign.Start);
  }
}
