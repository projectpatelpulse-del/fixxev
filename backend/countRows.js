const XLSX = require('xlsx');
const filePath = '/Users/patelpulseventures/Downloads/Fixxev 3/Fixxev/fixxev new product (1).xlsx';
const workbook = XLSX.readFile(filePath);
const sheet = workbook.Sheets[workbook.SheetNames[0]];

const raw = XLSX.utils.sheet_to_json(sheet, { header: 1 });
console.log(`Total Physical Rows (including header): ${raw.length}`);

let entriesWithData = 0;
raw.forEach((row, i) => {
    if (i === 0) return; // skip header
    if (row.some(cell => cell !== null && cell !== undefined && cell !== '')) {
        entriesWithData++;
    }
});

console.log(`Data rows containing any information: ${entriesWithData}`);
