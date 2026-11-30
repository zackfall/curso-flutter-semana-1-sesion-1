// Captura con Chrome DevTools Protocol (CDP) los estados del formulario
// de TaskFlow: errores de validación, selector de fecha, formulario
// válido y mensaje de retorno en la lista.
//
// Uso:
//   1. flutter build web
//   2. python -m http.server 8080 --directory build/web
//   3. brave --headless --remote-debugging-port=9333 ... http://127.0.0.1:8080/
//   4. node tool/capture_form.mjs errores fecha valido retorno
//      (agregar "retorno_fecha" para el mensaje con fecha elegida)
//
// La app nunca se recarga: cada estado se provoca con clics y
// pulsaciones reales en la UI.
import { writeFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const CDP_HTTP = 'http://127.0.0.1:9333';
const APP_URL = 'http://127.0.0.1:8080/';
const OUT_DIR = fileURLToPath(new URL('../docs/', import.meta.url));
const WIDTH = 412;
const HEIGHT = 915;
const SCALE = 3;

mkdirSync(OUT_DIR, { recursive: true });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function connect() {
  const targets = await (await fetch(`${CDP_HTTP}/json/list`)).json();
  const page = targets.find((t) => t.type === 'page' && t.webSocketDebuggerUrl);
  if (!page) throw new Error('No se encontró una pestaña de página en CDP.');
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((res, rej) => {
    ws.addEventListener('open', res, { once: true });
    ws.addEventListener('error', rej, { once: true });
  });

  let nextId = 0;
  const pending = new Map();
  const eventWaiters = [];

  ws.addEventListener('message', (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.id != null && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) reject(new Error(`${msg.method ?? ''} ${msg.error.message}`));
      else resolve(msg.result);
    } else if (msg.method) {
      for (const waiter of [...eventWaiters]) waiter(msg);
    }
  });

  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      const id = ++nextId;
      pending.set(id, { resolve, reject, method });
      ws.send(JSON.stringify({ id, method, params }));
    });

  const waitEvent = (method, timeoutMs = 20000) =>
    new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        eventWaiters.splice(eventWaiters.indexOf(handler), 1);
        reject(new Error(`Timeout esperando ${method}`));
      }, timeoutMs);
      const handler = (msg) => {
        if (msg.method !== method) return;
        clearTimeout(timer);
        eventWaiters.splice(eventWaiters.indexOf(handler), 1);
        resolve(msg.params);
      };
      eventWaiters.push(handler);
    });

  return { send, waitEvent, close: () => ws.close() };
}

async function main() {
  const phases = process.argv.slice(2);
  const { send, close } = await connect();

  await send('Page.enable');
  await send('Network.enable');
  await send('Emulation.setDeviceMetricsOverride', {
    width: WIDTH,
    height: HEIGHT,
    deviceScaleFactor: SCALE,
    mobile: true,
  });

  const shot = async (name) => {
    const { data } = await send('Page.captureScreenshot', {
      format: 'png',
      clip: { x: 0, y: 0, width: WIDTH, height: HEIGHT, scale: SCALE },
    });
    const file = path.join(OUT_DIR, `${name}.png`);
    writeFileSync(file, Buffer.from(data, 'base64'));
    console.log(`captura: ${file}`);
  };

  const click = async (x, y) => {
    await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y });
    await send('Input.dispatchMouseEvent', {
      type: 'mousePressed',
      x,
      y,
      button: 'left',
      clickCount: 1,
    });
    await send('Input.dispatchMouseEvent', {
      type: 'mouseReleased',
      x,
      y,
      button: 'left',
      clickCount: 1,
    });
    await sleep(250);
  };

  // Escribe texto carácter a carácter como si lo tecleara el usuario.
  const typeText = async (text) => {
    for (const ch of text) {
      const code = ch.charCodeAt(0);
      const down = {
        type: 'keyDown',
        key: ch,
        text: ch,
        unmodifiedText: ch,
        windowsVirtualKeyCode: code,
        nativeVirtualKeyCode: code,
      };
      await send('Input.dispatchKeyEvent', down);
      await send('Input.dispatchKeyEvent', { ...down, type: 'keyUp' });
      await sleep(25);
    }
    await sleep(300);
  };

  const backspace = async (times = 1) => {
    for (let i = 0; i < times; i++) {
      const down = {
        type: 'keyDown',
        key: 'Backspace',
        windowsVirtualKeyCode: 8,
        nativeVirtualKeyCode: 8,
      };
      await send('Input.dispatchKeyEvent', down);
      await send('Input.dispatchKeyEvent', { ...down, type: 'keyUp' });
      await sleep(25);
    }
    await sleep(300);
  };

  // Coordenadas (CSS px en un viewport de 412x915), medidas sobre las
  // capturas de la fase "explorar".
  const FAB = { x: 330, y: 875 };
  const GUARDAR = { x: 206, y: 440 };
  const TITULO = { x: 206, y: 100 };
  const DESCRIPCION = { x: 206, y: 205 };
  const FECHA = { x: 206, y: 365 };

  if (phases.includes('explorar')) {
    await send('Page.navigate', { url: APP_URL });
    await sleep(6000);
    await shot('explore_lista');
    await click(FAB.x, FAB.y);
    await sleep(1500);
    await shot('explore_formulario');
    close();
    return;
  }

  // Cada fase parte de la lista recién cargada para que las coordenadas
  // del formulario no cambien por errores visibles de otra fase.
  const openForm = async () => {
    await send('Page.navigate', { url: APP_URL });
    await sleep(6000);
    await click(FAB.x, FAB.y);
    await sleep(1500);
  };

  if (phases.includes('errores')) {
    await openForm();
    // Título vacío y descripción muy corta: ambos mensajes personalizados.
    await click(DESCRIPCION.x, DESCRIPCION.y);
    await sleep(300);
    await typeText('hola');
    await click(GUARDAR.x, GUARDAR.y);
    await sleep(800);
    await shot('formulario_errores');
  }

  if (phases.includes('fecha')) {
    await openForm();
    await click(FECHA.x, FECHA.y);
    await sleep(1500);
    await shot('formulario_fecha_picker');
    await click(206, 513); // día 16 (fila 3, columna W)
    await sleep(500);
    await click(341, 715); // botón "Aceptar"
    await sleep(800);
    await shot('formulario_fecha_elegida');
  }

  if (phases.includes('valido')) {
    await openForm();
    await click(TITULO.x, TITULO.y);
    await sleep(300);
    await typeText('Entregar informe de laboratorio');
    await click(DESCRIPCION.x, DESCRIPCION.y);
    await sleep(300);
    await typeText('Redactar conclusiones y adjuntar las gráficas.');
    await shot('formulario_valido');
  }

  if (phases.includes('retorno')) {
    // Continúa el formulario válido anterior: guarda y regresa a la lista.
    await click(GUARDAR.x, GUARDAR.y);
    await sleep(1200);
    await shot('mensaje_retorno');
  }

  if (phases.includes('retorno_fecha')) {
    // Formulario válido CON fecha opcional: el mensaje la muestra.
    await openForm();
    await click(FECHA.x, FECHA.y);
    await sleep(1500);
    await click(206, 513); // día 16 (fila 3, columna W)
    await sleep(500);
    await click(341, 715); // botón "Aceptar"
    await sleep(800);
    await click(TITULO.x, TITULO.y);
    await sleep(300);
    await typeText('Entregar informe de laboratorio');
    await sleep(300);
    await click(GUARDAR.x, GUARDAR.y);
    await sleep(1200);
    await shot('mensaje_retorno_fecha');
  }

  close();
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
