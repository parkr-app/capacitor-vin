import type { PermissionState, PluginListenerHandle } from '@capacitor/core';

export type VinSource = 'barcode' | 'text';

export interface BoundingBox {
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface FrameInfo {
  frameWidth: number;
  frameHeight: number;
}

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
  details?: VinDetails;
}

export interface VinDetails {
  modelYear: number;
  model?: string;
  series?: string;
  trim?: string;
  bodyClass?: string;
  doors?: number;
  driveType?: string;
  transmission?: string;
  fuelType?: string;
  secondaryFuelType?: string;
  electrification?: string;
  engineModel?: string;
  engineManufacturer?: string;
  engineConfiguration?: string;
  cylinders?: number;
  displacementLiters?: number;
  horsepower?: number;
  turbo?: boolean;
  batteryType?: string;
  batteryKwh?: number;
  grossWeight?: string;
  plantCity?: string;
  plantState?: string;
  plantCountry?: string;
  plantCompany?: string;
}

export interface VinResult extends Partial<FrameInfo> {
  vin: string;
  source: VinSource;
  checksumValid: boolean;
  info: VinInfo;
  box?: BoundingBox;
}

export interface VinOverlayStyle {
  boxColor?: string;
  boxBorderWidth?: number;
  boxCornerRadius?: number;
  labelBackgroundColor?: string;
  labelTextColor?: string;
  labelFontSize?: number;
  showLabel?: boolean;
}

export interface CameraOptions {
  isActive?: boolean;
  torch?: boolean;
  zoom?: number;
  throttle?: number;
  showOverlay?: boolean;
  overlayStyle?: VinOverlayStyle;
  region?: BoundingBox | null;
  showRegion?: boolean;
  showFps?: boolean;
  mockImage?: string;
  scansBarcodes?: boolean;
  scansText?: boolean;
}

export interface CameraFrame {
  x: number;
  y: number;
  width: number;
  height: number;
}

export type VinErrorCode = 'ERR_LICENSE_REQUIRED' | 'ERR_CAMERA' | 'ERR_FILE' | 'ERR_DATA';

export interface VinError {
  code: VinErrorCode;
  message: string;
}

export interface PermissionStatus {
  camera: PermissionState;
}

export interface VinPlugin {
  isValid(options: { vin: string }): Promise<{ valid: boolean }>;
  decode(options: { vin: string }): Promise<{ info: VinInfo | null }>;
  findInText(options: { text: string }): Promise<{ vins: string[] }>;
  scanImage(options: { path: string }): Promise<{ results: VinResult[] }>;
  startCamera(options?: CameraOptions & { frame?: CameraFrame }): Promise<void>;
  updateCamera(options: CameraOptions & { frame?: CameraFrame }): Promise<void>;
  stopCamera(): Promise<void>;
  setTelemetryEnabled(options: { enabled: boolean }): Promise<void>;
  checkPermissions(): Promise<PermissionStatus>;
  requestPermissions(): Promise<PermissionStatus>;
  addListener(eventName: 'vin', listener: (result: VinResult) => void): Promise<PluginListenerHandle>;
  addListener(eventName: 'error', listener: (error: VinError) => void): Promise<PluginListenerHandle>;
  removeAllListeners(): Promise<void>;
}
