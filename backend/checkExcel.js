const XLSX = require('xlsx');
const filePath = '/Users/patelpulseventures/Downloads/Fixxev 3/Fixxev/fixxev new product (1).xlsx';
const workbook = XLSX.readFile(filePath);
const sheet = workbook.Sheets[workbook.SheetNames[0]];

// Use {defval: ""} to ensure we see empty cells as well
const data = XLSX.utils.sheet_to_json(sheet, { defval: "" });

console.log(`Total rows detected in Excel: ${data.length}`);

const nameCount = {};
let emptyNames = 0;

data.forEach((row, index) => {
    const name = (row['Product name'] || "").trim();
    if (!name) {
        emptyNames++;
        console.log(`Row ${index + 2}: EMPTY PRODUCT NAME`);
    } else {
        nameCount[name] = (nameCount[name] || 0) + 1;
    }
});

console.log(`\nEmpty Product Names: ${emptyNames}`);

const sheetDuplicates = Object.keys(nameCount).filter(name => nameCount[name] > 1);
if (sheetDuplicates.length > 0) {
    console.log(`\nDuplicate Names found WITHIN the Excel sheet (${sheetDuplicates.length}):`);
    sheetDuplicates.forEach(name => {
        console.log(` - "${name}" appears ${nameCount[name]} times`);
    });
} else {
    console.log("\nNo duplicates found within the Excel sheet itself.");
}
