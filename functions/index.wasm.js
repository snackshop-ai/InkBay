export async function onRequest(context) {
  const url = new URL(context.request.url);
  const manifestResponse = await context.env.ASSETS.fetch(
    new Request(`${url.origin}/index.wasm.parts.json`)
  );
  if (!manifestResponse.ok) {
    return new Response("Missing WASM part manifest", { status: 500 });
  }

  const manifest = await manifestResponse.json();
  const partCount = Number(manifest.parts);
  if (!Number.isInteger(partCount) || partCount < 1 || partCount > 32) {
    return new Response("Invalid WASM part manifest", { status: 500 });
  }

  const chunks = [];
  let total = 0;
  for (let part = 1; part <= partCount; part += 1) {
    const response = await context.env.ASSETS.fetch(
      new Request(`${url.origin}/index.wasm.part${part}`)
    );
    if (!response.ok) {
      return new Response(`Missing WASM part ${part}`, { status: 500 });
    }
    const chunk = await response.arrayBuffer();
    chunks.push(chunk);
    total += chunk.byteLength;
  }

  const merged = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    merged.set(new Uint8Array(chunk), offset);
    offset += chunk.byteLength;
  }

  return new Response(merged, {
    headers: {
      "cache-control": "public, max-age=31536000, immutable",
      "content-type": "application/wasm"
    }
  });
}
