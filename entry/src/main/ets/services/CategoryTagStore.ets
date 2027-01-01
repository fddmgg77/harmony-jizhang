import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

/** 标签来源：预置（可改名不可删）、系统（其他，固定最后）、用户自建（可改名可删） */
export type CategoryTagKind = 'preset' | 'system' | 'custom';

export interface CategoryTag {
  id: string;
  name: string;
  color: string;
  kind: CategoryTagKind;
  order: number;
}

interface CategoryTagStorage {
  version: number;
  tags: CategoryTag[];
}

interface CategoryTagDecodeResult {
  tags: CategoryTag[];
  persist: boolean;
}

export interface CategoryTagResult {
  tags: CategoryTag[];
  error: string;
}

export interface CategoryTagRenameResult {
  tags: CategoryTag[];
  error: string;
  previousName: string;
}

const PREFERENCES_NAME: string = 'category_tags';
const TAGS_KEY: string = 'tagSet';
const STORAGE_VERSION: number = 1;
const OTHER_TAG_ID: string = 'system-other';
const PALETTE: string[] = ['#2457C5', '#16845B', '#B54708', '#7A5AF8', '#0E9384', '#DC6803', '#D92D20', '#475467'];
const PRESET_TAG_NAMES: string[] = ['餐饮', '买菜', '购物', '汽车', '电动车', '交通', '通讯', 'AI', '孩子', '社交', '住房'];

/** 系统标签名，固定排最后且不可改名、不可删除 */
export const OTHER_TAG_NAME: string = '其他';
/** 新建账目默认选中的分类（「餐饮」标签，改名后按当前名称取） */
export const DEFAULT_TAG_NAME: string = '餐饮';
/** 「餐饮」固定排在第一位，不可拖动、不可删除 */
export const PINNED_TAG_ID: string = 'preset-1';
const DEFAULT_TAG_ID: string = PINNED_TAG_ID;
/** 编辑页默认展示的标签数量，超出部分收进「加载全部」 */
export const VISIBLE_TAG_COUNT: number = 3;
/** 超过该数量时提示用户精简，不做硬性拦截 */
export const MAX_TAG_COUNT: number = 50;

export function createDefaultCategoryTags(): CategoryTag[] {
  const tags: CategoryTag[] = [];
  PRESET_TAG_NAMES.forEach((name: string, index: number) => {
    tags.push({
      id: 'preset-' + (index + 1).toString(),
      name: name,
      color: PALETTE[index % PALETTE.length],
      kind: 'preset',
      order: index
    });
  });
  tags.push({
    id: OTHER_TAG_ID,
    name: OTHER_TAG_NAME,
    color: PALETTE[tags.length % PALETTE.length],
    kind: 'system',
    order: tags.length
  });
  return tags;
}

function cloneTag(tag: CategoryTag): CategoryTag {
  return { id: tag.id, name: tag.name, color: tag.color, kind: tag.kind, order: tag.order };
}

/** 按 order 排序：「餐饮」强制第一位、系统标签强制最后，并重排 order 为连续序号 */
export function normalizeCategoryTags(tags: CategoryTag[]): CategoryTag[] {
  const sorted: CategoryTag[] = tags.map((tag: CategoryTag) => cloneTag(tag));
  sorted.sort((left: CategoryTag, right: CategoryTag) => left.order - right.order);
  const pinnedTags: CategoryTag[] = [];
  const ordered: CategoryTag[] = [];
  const systemTags: CategoryTag[] = [];
  sorted.forEach((tag: CategoryTag) => {
    if (tag.kind === 'system') {
      systemTags.push(tag);
    } else if (tag.id === PINNED_TAG_ID) {
      pinnedTags.push(tag);
    } else {
      ordered.push(tag);
    }
  });
  const result: CategoryTag[] = [];
  pinnedTags.forEach((tag: CategoryTag) => result.push(tag));
  ordered.forEach((tag: CategoryTag) => result.push(tag));
  systemTags.forEach((tag: CategoryTag) => result.push(tag));
  result.forEach((tag: CategoryTag, index: number) => {
    tag.order = index;
  });
  return result;
}

/** 补齐缺失的系统标签，保证「其他」始终存在且排在最后 */
export function ensureCategoryTags(tags: CategoryTag[]): CategoryTag[] {
  if (tags.length === 0) {
    return createDefaultCategoryTags();
  }
  let hasSystem: boolean = false;
  tags.forEach((tag: CategoryTag) => {
    if (tag.kind === 'system') {
      hasSystem = true;
    }
  });
  const completed: CategoryTag[] = tags.map((tag: CategoryTag) => cloneTag(tag));
  if (!hasSystem) {
    completed.push({
      id: OTHER_TAG_ID,
      name: OTHER_TAG_NAME,
      color: PALETTE[completed.length % PALETTE.length],
      kind: 'system',
      order: completed.length
    });
  }
  return normalizeCategoryTags(completed);
}

function decodeTag(value: CategoryTag): CategoryTag | undefined {
  if (value === undefined || value === null) {
    return undefined;
  }
  if (typeof value.id !== 'string' || value.id.length === 0) {
    return undefined;
  }
  if (typeof value.name !== 'string' || value.name.length === 0) {
    return undefined;
  }
  if (typeof value.color !== 'string' || value.color.length === 0) {
    return undefined;
  }
  if (value.kind !== 'preset' && value.kind !== 'system' && value.kind !== 'custom') {
    return undefined;
  }
  if (typeof value.order !== 'number' || value.order < 0) {
    return undefined;
  }
  return { id: value.id, name: value.name, color: value.color, kind: value.kind, order: value.order };
}

function decodeCategoryTags(raw: string): CategoryTagDecodeResult {
  if (raw.length === 0) {
    return { tags: createDefaultCategoryTags(), persist: true };
  }
  try {
    const parsed = JSON.parse(raw) as CategoryTagStorage;
    if (parsed === undefined || parsed === null || !Array.isArray(parsed.tags) || parsed.tags.length === 0) {
      return { tags: createDefaultCategoryTags(), persist: true };
    }
    const tags: CategoryTag[] = [];
    for (const item of parsed.tags) {
      const tag = decodeTag(item);
      if (tag === undefined) {
        return { tags: createDefaultCategoryTags(), persist: true };
      }
      tags.push(tag);
    }
    let systemCount: number = 0;
    tags.forEach((tag: CategoryTag) => {
      if (tag.kind === 'system') {
        systemCount++;
      }
    });
    if (systemCount !== 1) {
      return { tags: ensureCategoryTags(tags), persist: true };
    }
    return { tags: normalizeCategoryTags(tags), persist: false };
  } catch (error) {
    return { tags: createDefaultCategoryTags(), persist: true };
  }
}

function encodeCategoryTags(tags: CategoryTag[]): string {
  const storage: CategoryTagStorage = { version: STORAGE_VERSION, tags: tags };
  return JSON.stringify(storage);
}

export async function loadCategoryTags(context: common.Context): Promise<CategoryTag[]> {
  await preferences.removePreferencesFromCache(context, PREFERENCES_NAME);
  const store = await preferences.getPreferences(context, PREFERENCES_NAME);
  let raw: string = '';
  if (store.hasSync(TAGS_KEY)) {
    const value = store.getSync(TAGS_KEY, '');
    if (typeof value === 'string') {
      raw = value;
    }
  }
  const decoded = decodeCategoryTags(raw);
  if (decoded.persist) {
    store.putSync(TAGS_KEY, encodeCategoryTags(decoded.tags));
    await store.flush();
  }
  return decoded.tags;
}

export async function saveCategoryTags(context: common.Context, tags: CategoryTag[]): Promise<void> {
  if (!Array.isArray(tags) || tags.length === 0) {
    throw new Error('标签列表无效');
  }
  const normalized = normalizeCategoryTags(tags);
  const store = await preferences.getPreferences(context, PREFERENCES_NAME);
  store.putSync(TAGS_KEY, encodeCategoryTags(normalized));
  await store.flush();
}

/** 新建账目应选中的分类：跟随「餐饮」标签的当前名称，标签被改名后不会落到已停用的旧名 */
export function defaultCategoryName(tags: CategoryTag[]): string {
  const defaultTag = findCategoryTag(tags, DEFAULT_TAG_ID);
  if (defaultTag !== undefined) {
    return defaultTag.name;
  }
  const visible = visibleCategoryTags(tags);
  return visible.length > 0 ? visible[0].name : OTHER_TAG_NAME;
}

/** 默认展示的前 3 个标签 */
export function visibleCategoryTags(tags: CategoryTag[]): CategoryTag[] {
  const normalized = normalizeCategoryTags(tags);
  const visible: CategoryTag[] = [];
  for (let index = 0; index < normalized.length && index < VISIBLE_TAG_COUNT; index++) {
    visible.push(normalized[index]);
  }
  return visible;
}

/** 固定第一位的「餐饮」标签 */
export function pinnedCategoryTag(tags: CategoryTag[]): CategoryTag | undefined {
  return findCategoryTag(tags, PINNED_TAG_ID);
}

export function findCategoryTag(tags: CategoryTag[], id: string): CategoryTag | undefined {
  for (const tag of tags) {
    if (tag.id === id) {
      return tag;
    }
  }
  return undefined;
}

export function validateCategoryTagName(tags: CategoryTag[], name: string, excludeId: string): string {
  const trimmed = name.trim();
  if (trimmed.length === 0) {
    return '标签名称不能为空';
  }
  let duplicated: boolean = false;
  tags.forEach((tag: CategoryTag) => {
    if (tag.id !== excludeId && tag.name === trimmed) {
      duplicated = true;
    }
  });
  if (duplicated) {
    return '已有同名标签「' + trimmed + '」';
  }
  return '';
}

export function addCategoryTag(tags: CategoryTag[], name: string): CategoryTagResult {
  const trimmed = name.trim();
  const error = validateCategoryTagName(tags, trimmed, '');
  if (error.length > 0) {
    return { tags: tags, error: error };
  }
  const normalized = normalizeCategoryTags(tags);
  let insertIndex: number = normalized.length;
  for (let index = 0; index < normalized.length; index++) {
    if (normalized[index].kind === 'system') {
      insertIndex = index;
      break;
    }
  }
  normalized.splice(insertIndex, 0, {
    id: 'custom-' + Date.now().toString() + '-' + Math.floor(Math.random() * 1000).toString(),
    name: trimmed,
    color: PALETTE[normalized.length % PALETTE.length],
    kind: 'custom',
    order: insertIndex
  });
  normalized.forEach((tag: CategoryTag, index: number) => {
    tag.order = index;
  });
  return { tags: normalized, error: '' };
}

export function renameCategoryTag(tags: CategoryTag[], id: string, newName: string): CategoryTagRenameResult {
  const target = findCategoryTag(tags, id);
  if (target === undefined) {
    return { tags: tags, error: '标签不存在', previousName: '' };
  }
  if (target.kind === 'system') {
    return { tags: tags, error: '「' + OTHER_TAG_NAME + '」不支持改名', previousName: '' };
  }
  const trimmed = newName.trim();
  const error = validateCategoryTagName(tags, trimmed, id);
  if (error.length > 0) {
    return { tags: tags, error: error, previousName: '' };
  }
  if (trimmed === target.name) {
    return { tags: tags, error: '', previousName: target.name };
  }
  const previousName = target.name;
  const updated: CategoryTag[] = [];
  tags.forEach((tag: CategoryTag) => {
    if (tag.id === id) {
      updated.push({ id: tag.id, name: trimmed, color: tag.color, kind: tag.kind, order: tag.order });
    } else {
      updated.push(cloneTag(tag));
    }
  });
  return { tags: normalizeCategoryTags(updated), error: '', previousName: previousName };
}

export function deleteCategoryTag(tags: CategoryTag[], id: string): CategoryTagResult {
  const target = findCategoryTag(tags, id);
  if (target === undefined) {
    return { tags: tags, error: '标签不存在' };
  }
  if (target.kind !== 'custom') {
    return { tags: tags, error: '预置标签和「' + OTHER_TAG_NAME + '」不支持删除' };
  }
  const kept: CategoryTag[] = [];
  tags.forEach((tag: CategoryTag) => {
    if (tag.id !== id) {
      kept.push(tag);
    }
  });
  return { tags: normalizeCategoryTags(kept), error: '' };
}

/** 按给定 id 顺序重排（「其他」始终被放到最后） */
export function reorderCategoryTags(tags: CategoryTag[], orderedIds: string[]): CategoryTag[] {
  const positions: Map<string, number> = new Map<string, number>();
  orderedIds.forEach((id: string, index: number) => {
    positions.set(id, index);
  });
  const sorted: CategoryTag[] = tags.map((tag: CategoryTag) => cloneTag(tag));
  sorted.sort((left: CategoryTag, right: CategoryTag) => {
    const leftOrder = positions.has(left.id) ? (positions.get(left.id) as number) : Number.MAX_SAFE_INTEGER;
    const rightOrder = positions.has(right.id) ? (positions.get(right.id) as number) : Number.MAX_SAFE_INTEGER;
    return leftOrder - rightOrder;
  });
  // 必须先把 order 重写为新位置，否则 normalizeCategoryTags 会按旧 order 排回原顺序
  sorted.forEach((tag: CategoryTag, index: number) => {
    tag.order = index;
  });
  return normalizeCategoryTags(sorted);
}
