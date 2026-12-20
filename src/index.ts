import { registerPlugin } from '@capacitor/core';

import type { BoundingBox, FrameInfo, VinPlugin } from './definitions';

const Vin = registerPlugin<VinPlugin>('Vin', {
  web: () => import('./web').then((m) => new m.VinWeb()),
});

export function toViewRect(box: BoundingBox, frame: FrameInfo, view: { width: number; height: number }): BoundingBox {
  const scale = Math.max(view.width / frame.frameWidth, view.height / frame.frameHeight);
  const displayedWidth = frame.frameWidth * scale;
  const displayedHeight = frame.frameHeight * scale;
  const offsetX = (view.width - displayedWidth) / 2;
  const offsetY = (view.height - displayedHeight) / 2;
  return {
    x: offsetX + box.x * displayedWidth,
    y: offsetY + box.y * displayedHeight,
    width: box.width * displayedWidth,
    height: box.height * displayedHeight,
  };
}

export * from './definitions';
export { Vin };
