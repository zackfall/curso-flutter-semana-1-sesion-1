// Captura con Chrome DevTools Protocol (CDP) los estados asíncronos de
// TaskFlow: carga, lista, vacío, error y recuperación con "Reintentar".
//
// Uso:
//   1. python -m http.server 8080 --directory build/web
//   2. brave --headless --remote-debugging-port=9333 ... http://127.0.0.1:8080/
//   3. node tool/capture_states.mjs lista carga vacio error reintento detalle
//
// La app nunca se recarga ni se reinicia: cada estado se provoca con
// interceptación de red (Fetch domain de CDP) y clics reales en la UI.
import { writeFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const CDP_HTTP = 'http://127.0.0.1:9333';
const APP_URL = 'http://127.0.0.1:8080/';
const OUT_DIR = fileURLToPath(new URL('../docs/', import.meta.url));
const WIDTH = 412;
const HEIGHT = 915;
const SCALE = 3; // igual que los goldens existentes (1236x2745)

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
  const { send, waitEvent, close } = await connect();

  await send('Page.enable');
  await send('Network.enable');
  await send('Emulation.setDeviceMetricsOverride', {
    width: WIDTH,
    height: HEIGHT,
    deviceScaleFactor: SCALE,
    mobile: true,
  });

  const evaluate = async (expression) => {
    const { result, exceptionDetails } = await send('Runtime.evaluate', {
      expression,
      returnByValue: true,
    });
    if (exceptionDetails) throw new Error(exceptionDetails.text);
    return result.value;
  };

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
  };

  // Coordenadas de los elementos (CSS px en un viewport de 412x915).
  const REFRESH = { x: 380, y: 32 }; // ícono de actualizar en el AppBar
  const RETRY = { x: 206, y: 500 }; // botón centrado "Reintentar"

  const enableIntercept = async () =>
    send('Fetch.enable', {
      patterns: [{ urlPattern: '*jsonplaceholder*', requestStage: 'Request' }],
    });
  const disableIntercept = () => send('Fetch.disable');

  const fulfillTodos = async (body) => {
    const { requestId } = await waitEvent('Fetch.requestPaused');
    await send('Fetch.fulfillRequest', {
      requestId,
      responseCode: 200,
      responseHeaders: [
        { name: 'content-type', value: 'application/json; charset=utf-8' },
        { name: 'access-control-allow-origin', value: '*' },
      ],
      body: Buffer.from(body).toString('base64'),
    });
  };

  const failTodos = async () => {
    const { requestId } = await waitEvent('Fetch.requestPaused');
    await send('Fetch.failRequest', { requestId, errorReason: 'Failed' });
  };

  const waitForTodos = async () => {
    const pendingRequest = waitEvent('Network.requestWillBeSent', 30000).then(
      (p) => p,
    );
    // Se dispara ya después de navegar; por eso se registra antes del clic.
    return pendingRequest;
  };

  if (phases.includes('lista') || phases.length === 0) {
    const loaded = waitForTodos();
    await send('Page.navigate', { url: APP_URL });
    await loaded;
    // Espera a que Flutter pinte y llegue la respuesta real.
    for (let i = 0; i < 60; i++) {
      const ready = await evaluate(
        "!!document.querySelector('flutter-view')",
      ).catch(() => false);
      if (ready) break;
      await sleep(250);
    }
    await sleep(3000);
    await shot('estado_lista');
  }

  if (phases.includes('carga')) {
    // Deja la petición pausada para capturar el estado de carga real.
    await enableIntercept();
    const paused = waitEvent('Fetch.requestPaused');
    await click(REFRESH.x, REFRESH.y);
    await paused;
    await sleep(600);
    await shot('estado_carga');
    await disableIntercept();
    // Cancela la petición pausada para no dejar la app colgada.
    const { requestId } = { requestId: null };
    if (requestId) await send('Fetch.continueRequest', { requestId });
  }

  if (phases.includes('vacio')) {
    await enableIntercept();
    const fulfilled = fulfillTodos('[]');
    await click(REFRESH.x, REFRESH.y);
    await fulfilled;
    await sleep(1000);
    await shot('estado_vacio');
    await disableIntercept();
  }

  if (phases.includes('error')) {
    await enableIntercept();
    const failed = failTodos();
    await click(REFRESH.x, REFRESH.y);
    await failed;
    await sleep(1000);
    await shot('estado_error');
    await disableIntercept();
  }

  if (phases.includes('reintento')) {
    // Sin interceptación: "Reintentar" vuelve a consultar la API real
    // y la lista regresa sin reiniciar la app.
    const loaded = waitEvent('Network.loadingFinished', 30000);
    await click(RETRY.x, RETRY.y);
    await loaded;
    await sleep(2500);
    await shot('reintento_recupera');
  }

  if (phases.includes('detalle')) {
    await click(206, 130); // primera tarjeta de la lista
    await sleep(1500);
    await shot('detalle_remoto');
  }

  close();
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
