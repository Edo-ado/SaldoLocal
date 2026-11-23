const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");
const codigo = readFileSync(join(__dirname, "referencia_webview/model.js"), "utf8");

const resultado = runInNewContext(codigo + `
  const expresiones = ["2+3*4-1", "-8/4/2", "10-3-2", "1,25 * 3",
    "0.1+0.2", "1.005", "-1.125", "1/0", "10+(2)", "2*-3", "1e2",
    "90071992547410", "90071992547409.91"];
  const libro = makeBook("Paridad");
  libro.accounts = [
    {id:"origen", initial:100, opened:"2026-02-01", rate:1},
    {id:"usd", initial:0, opened:"2026-02-01", rate:500},
  ];
  const traslado = {id:"traslado", account:"origen", to:"usd",
    value:1782, type:"Transferencia", date:"2026-02-28"};
  const guardar = (datos, id) => saveEntry(libro, datos, id);
  const primero = guardar(traslado);
  libro.accounts[1].rate = 550;
  const editado = guardar(traslado, primero.id);
  ({
    importes: expresiones.map(e => {
      try { return [e, Math.round(amount(e)*100)]; } catch { return [e, null]; }
    }),
    cambio: [primero, editado].map(m => [m.destRate, Math.round(m.received*100)]),
    saldos: ["2026-01-31", "2026-02-27", "2026-02-28"].map(
      fecha => Math.round(balance(libro, libro.accounts[0], fecha)*100)
    ),
    fechas: ["2024-02-29", "2026-02-29", "2026-2-01", "2026-02-30"].map(fecha => {
      try { guardar({...traslado, date:fecha}); return [fecha, true]; }
      catch { return [fecha, false]; }
    }),
  })
`, { crypto: require("node:crypto").webcrypto });
process.stdout.write(JSON.stringify(resultado));
