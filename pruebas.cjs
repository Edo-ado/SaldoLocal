const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");
const context = vm.createContext({
  crypto: require("node:crypto").webcrypto,
  assert,
  console,
  structuredClone,
});
for (const name of ["model", "copia"])
  vm.runInContext(
    fs.readFileSync(path.join(__dirname, "assets", name + ".js"), "utf8"),
    context,
  );
vm.runInContext(
  `
const book=makeBook('Prueba');
const accounts=[{id:'b',name:'Banco',currency:'CRC',initial:30000,rate:1},{id:'c',name:'Efectivo',currency:'CRC',initial:5000,rate:1}];
book.accounts=accounts;
const standard={date:'2026-11-19',member:'Yo',account:'b',category:'Comida'};
const add=(fields,id)=>saveEntry(book,{...standard,...fields},id);
const check=(bank,cash,expense)=>{
  assert.equal(balance(book,accounts[0]),bank);
  assert.equal(balance(book,accounts[1]),cash);
  assert.equal(book.entries.filter(e=>e.type==='Gasto').reduce((s,e)=>s+e.value,0),expense);
};
add({type:'Gasto',value:'2*500'});check(29000,5000,1000);
const tx=add({type:'Transferencia',to:'c',value:'10000',fee:500});
check(18500,15000,1500);
add({type:'Transferencia',to:'c',value:8000},tx.id);check(20500,13000,1500);
book.entries=book.entries.filter(e=>e.id!==tx.id);check(28500,5000,1500);
assert.throws(()=>add({type:'Transferencia',to:'b',value:10}));
assert.throws(()=>amount('1/0'));
assert.equal(amount('2+3*4-1'),13);
const dollar={id:'d',name:'Dólares',currency:'USD',rate:500,initial:10};
book.accounts.push(dollar);
const fx=add({type:'Transferencia',to:'d',value:2000});assert.equal(fx.received,4);
assert.equal(balance(book,dollar),14);
book.schedules.push({id:'s',data:{...standard,type:'Ingreso',value:100},next:'2026-01-31',anchor:31,cycle:'Mensual'});
postDue(book,'2026-03-31');
assert.equal(book.schedules[0].next,'2026-04-30');
assert.deepEqual(book.entries.filter(e=>e.type==='Ingreso').map(e=>e.date),['2026-01-31','2026-02-28','2026-03-31']);
const count=book.entries.length;postDue(book,'2026-03-31');assert.equal(book.entries.length,count);
const copy=validateBackup(JSON.parse(JSON.stringify({version:1,active:book.id,books:[book]})));
assert.equal(copy.books[0].entries.length,count);
const bad=JSON.parse(JSON.stringify(copy));bad.books[0].schedules[0].anchor=0;
assert.throws(()=>validateBackup(bad));
assert.deepEqual(parseCsv('a,b\\r\\n1,"dos, tres"\\r\\n2,"a""b"'),[['a','b'],['1','dos, tres'],['2','a"b']]);
assert.throws(()=>parseCsv('1,"mal'));
assert.equal(makeBook('Otro').entries.length,0);
const loans=makeBook('Préstamos');
loans.accounts=[{id:'bank',initial:10000,rate:1},{id:'pay',initial:-3000,rate:1},{id:'due',initial:2000,rate:1}];
assert.deepEqual(position(loans),{assets:12000,debt:3000,net:9000});
const payment=saveEntry(loans,{...standard,type:'Transferencia',account:'bank',to:'pay',value:1000});
assert.deepEqual(position(loans),{assets:11000,debt:2000,net:9000});
saveEntry(loans,{...standard,type:'Transferencia',account:'due',to:'bank',value:500});
assert.equal(balance(loans,loans.accounts[2]),1500);
assert.equal(balance(loans,loans.accounts[0]),9500);
assert.equal(loans.entries.filter(e=>e.type!=='Transferencia').length,0);
loans.entries=loans.entries.filter(e=>e.id!==payment.id);
assert.deepEqual(position(loans),{assets:12000,debt:3000,net:9000});
console.log('Pruebas aprobadas: gasto, transferencia, comisión independiente, edición, borrado, cambio, calculadora, calendario, idempotencia, copia, CSV y libros.');
`,
  context,
);
