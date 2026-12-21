import { Vin } from 'capacitor-vin';

const resultBox = document.getElementById('result');
const controls = document.getElementById('controls');
const state = { zoom: 1, torch: false, restrict: false, usingPhoto: false };
const scanArea = { x: 0.05, y: 0.12, width: 0.9, height: 0.25 };

function frame() {
  const { x, y, width, height } = document.getElementById('camera').getBoundingClientRect();
  return { x, y, width, height };
}

function button(label, isOn, onClick) {
  const element = document.createElement('button');
  element.textContent = label;
  element.className = isOn ? 'on' : '';
  element.addEventListener('click', onClick);
  return element;
}

function renderControls() {
  controls.replaceChildren(
    ...[1, 2, 3, 5].map((level) =>
      button(`${level}×`, state.zoom === level, () => {
        state.zoom = level;
        Vin.updateCamera({ zoom: level });
        renderControls();
      }),
    ),
    button('Torch', state.torch, () => {
      state.torch = !state.torch;
      Vin.updateCamera({ torch: state.torch });
      renderControls();
    }),
    button('Area', state.restrict, () => {
      state.restrict = !state.restrict;
      Vin.updateCamera({ region: state.restrict ? scanArea : null });
      renderControls();
    }),
  );
}

function hint(text) {
  resultBox.className = 'hint';
  resultBox.textContent = text;
}

function row(label, value) {
  const element = document.createElement('div');
  element.className = 'row';
  const name = document.createElement('span');
  name.textContent = label;
  const content = document.createElement('span');
  content.textContent = value;
  element.append(name, content);
  return element;
}

function showResult(result) {
  const { info } = result;
  const source = document.createElement('div');
  source.id = 'source';
  source.textContent = result.source === 'barcode' ? 'Read from barcode' : 'Read from text';
  const vin = document.createElement('div');
  vin.id = 'vin';
  vin.textContent = result.vin;
  const rows = [
    ['Make', info.make],
    ['Manufacturer', info.manufacturer],
    ['Country', info.country],
    ['Region', info.region],
    ['Vehicle type', info.vehicleType],
    ['Model', info.details?.model],
    ['Trim', info.details?.trim],
    ['Body', info.details?.bodyClass],
    ['Model year', info.modelYears.join(' or ')],
    ['Check digit', `${info.checkDigit} ${info.checksumValid ? 'valid' : 'not valid'}`],
  ]
    .filter(([, value]) => value)
    .map(([label, value]) => row(label, value));
  const again = document.createElement('button');
  again.id = 'again';
  again.textContent = 'Scan again';
  again.addEventListener('click', () => {
    hint('Point at a VIN label or barcode');
    Vin.updateCamera({ isActive: true });
  });
  resultBox.className = '';
  resultBox.replaceChildren(source, vin, ...rows, again);
}

async function start() {
  await Vin.addListener('vin', (result) => {
    Vin.updateCamera({ isActive: false });
    showResult(result);
  });
  await Vin.addListener('error', async (event) => {
    if (event.code === 'ERR_CAMERA' && !state.usingPhoto) {
      state.usingPhoto = true;
      await Vin.updateCamera({ mockImage: 'jincheng-phone.jpg' });
      return;
    }
    hint(event.message);
  });
  const { camera } = await Vin.requestPermissions();
  if (camera !== 'granted') {
    hint('Allow camera access in Settings.');
    return;
  }
  await Vin.startCamera({ frame: frame(), showFps: true, overlayStyle: { boxColor: '#FFD60A' } });
  renderControls();
  window.addEventListener('resize', () => Vin.updateCamera({ frame: frame() }));
}

start().catch((e) => hint(String(e?.message ?? e)));
