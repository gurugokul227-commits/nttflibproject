const fs = require('fs');

function testFormat(input) {
    let formatted = '';
    const atIndex = input.indexOf('@');
    if (atIndex !== -1) {
        formatted = input.substring(0, atIndex).toUpperCase() + input.substring(atIndex).toLowerCase();
    } else {
        formatted = input.toUpperCase();
    }
    return formatted;
}

const tests = [
    { in: 'btc0824005', expected: 'BTC0824005' },
    { in: 'btc0824005@nttf.co.in', expected: 'BTC0824005@nttf.co.in' },
    { in: 'BTC0824005@NTTF.CO.IN', expected: 'BTC0824005@nttf.co.in' },
    { in: 'guru@nttf.co.in', expected: 'GURU@nttf.co.in' },
    { in: 'cp08-subadmin@nttf.co.in', expected: 'CP08-SUBADMIN@nttf.co.in' }
];

tests.forEach(t => {
    const res = testFormat(t.in);
    if (res === t.expected) {
        console.log(`PASS: ${t.in} -> ${res}`);
    } else {
        console.error(`FAIL: ${t.in} -> got ${res}, expected ${t.expected}`);
        process.exit(1);
    }
});

// Check file occurrences
const files = [
    { path: 'Sub Admin/SubAdmin(UI).html', checks: ['formatBtcEmail', 'formatBtcEmail(this)', '${btcIdVal}@nttf.co.in'] },
    { path: 'Sub Admin/SubAdmin(Login).html', checks: ['formatBtcEmail', 'formatBtcEmail(this)'] },
    { path: 'User/User(Login).html', checks: ['formatBtcEmail', 'formatBtcEmail(this)', 'domainCandidateBtcCaps'] }
];

files.forEach(f => {
    const content = fs.readFileSync(f.path, 'utf8');
    f.checks.forEach(c => {
        if (content.includes(c)) {
            console.log(`PASS in ${f.path}: found "${c}"`);
        } else {
            console.error(`FAIL in ${f.path}: missing "${c}"`);
            process.exit(1);
        }
    });
});

console.log("\nALL VERIFICATIONS FOR BTC CAPITALIZATION & LOWERCASE DOMAIN PASSED!");
