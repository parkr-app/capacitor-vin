import { WebPlugin } from '@capacitor/core';

import type { PermissionStatus, VinInfo, VinPlugin, VinResult } from './definitions';

export class VinWeb extends WebPlugin implements VinPlugin {
  private unsupported(): never {
    throw this.unavailable('capacitor-vin runs on iOS and Android only.');
  }

  async isValid(): Promise<{ valid: boolean }> {
    this.unsupported();
  }

  async decode(): Promise<{ info: VinInfo | null }> {
    this.unsupported();
  }

  async findInText(): Promise<{ vins: string[] }> {
    this.unsupported();
  }

  async scanImage(): Promise<{ results: VinResult[] }> {
    this.unsupported();
  }

  async startCamera(): Promise<void> {
    this.unsupported();
  }

  async updateCamera(): Promise<void> {
    this.unsupported();
  }

  async stopCamera(): Promise<void> {
    this.unsupported();
  }

  async setTelemetryEnabled(): Promise<void> {
    this.unsupported();
  }

  async checkPermissions(): Promise<PermissionStatus> {
    this.unsupported();
  }

  async requestPermissions(): Promise<PermissionStatus> {
    this.unsupported();
  }
}
