import { registerPlugin } from '@capacitor/core';

import type { VinPlugin } from './definitions';

const Vin = registerPlugin<VinPlugin>('Vin', {
  web: () => import('./web').then((m) => new m.VinWeb()),
});

export * from './definitions';
export { Vin };
