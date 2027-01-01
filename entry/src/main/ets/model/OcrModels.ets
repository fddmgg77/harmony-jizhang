import type { DraftEntry } from './LedgerModels';

export interface OcrLine {
  text: string;
  left: number;
  top: number;
  right: number;
  bottom: number;
  centerY: number;
  height: number;
}

export interface OcrRecognizedPage {
  pageNumber: number;
  lines: OcrLine[];
  rawText: string;
  captureTime?: number;
  imageWidth?: number;
}

export interface OcrRecognitionResult {
  pages: OcrRecognizedPage[];
}

export interface OcrImportResult {
  drafts: DraftEntry[];
  rawText: string;
  /** 无法识别来源、自动兜底也解析不出账目的截图页码 */
  skippedPages: number[];
}

export interface DraftValidationError {
  id: string;
  message: string;
}
