const http = require('http');

const options = {
  hostname: 'localhost',
  port: 5001,
  path: '/api/bill-of-supply',
  method: 'GET',
  headers: {
    // In a real app we'd need auth token, but I'll check if it fails or returns something.
  }
};

const req = http.request(options, (res) => {
  let body = '';
  res.on('data', d => body += d);
  res.on('end', () => {
    console.log(`STATUS: ${res.statusCode}`);
    console.log(`BODY: ${body}`);
  });
});

req.on('error', (e) => {
  console.error(`ERROR: ${e.message}`);
});

req.end();
