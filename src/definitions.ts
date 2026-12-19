import type { PluginListenerHandle } from '@capacitor/core';

export type VinSource = 'barcode' | 'text';

export interface VinInfo {
  vin: string;
  wmi: string;
  vds: string;
  vis: string;
  region?: string;
  country?: string;
  make?: string;
  manufacturer?: string;
  vehicleType?: string;
  modelYears: number[];
  plantCode: string;
  serialNumber: string;
  checkDigit: string;
  checksumValid: boolean;
  checksumRequired: boolean;
}

export interface VinResult {
  vin: string;
  source: VinSource;
  checksumValid: boolean;
  info: VinInfo;
}

export interface CameraOptions {
  torch?: boolean;
  scansBarcodes?: boolean;
  scansText?: boolean;
}

export interface VinError {
  code: string;
  message: string;
}

export interface VinPlugin {
  isValid(options: { vin: string }): Promise<{ valid: boolean }>;
  decode(options: { vin: string }): Promise<{ info: VinInfo | null }>;
  findInText(options: { text: string }): Promise<{ vins: string[] }>;
  scanImage(options: { path: string }): Promise<{ results: VinResult[] }>;
  startCamera(options?: CameraOptions): Promise<void>;
  updateCamera(options: CameraOptions): Promise<void>;
  stopCamera(): Promise<void>;
  requestCameraPermission(): Promise<{ granted: boolean }>;
  addListener(eventName: 'vin', listener: (result: VinResult) => void): Promise<PluginListenerHandle>;
  addListener(eventName: 'error', listener: (error: VinError) => void): Promise<PluginListenerHandle>;
  removeAllListeners(): Promise<void>;
}
