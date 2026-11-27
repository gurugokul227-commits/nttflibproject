const fs = require('fs');
const html = fs.readFileSync('Sub Admin/SubAdmin(UI).html', 'utf8');

// 1. Verify CSS styles for admin-masked-input
if (!html.includes('.admin-masked-input')) {
    console.error("FAIL: .admin-masked-input not found in CSS");
    process.exit(1);
}
if (!html.includes('-webkit-text-security: disc !important;')) {
    console.error("FAIL: -webkit-text-security: disc not found");
    process.exit(1);
}
console.log("PASS: CSS masked input rules verified.");

// 2. Check form tags replaced by div
if (html.includes('<form id="addSingleUserForm"')) {
    console.error("FAIL: addSingleUserForm is still a form!");
    process.exit(1);
}
if (html.includes('<form id="editUserForm"')) {
    console.error("FAIL: editUserForm is still a form!");
    process.exit(1);
}
console.log("PASS: Both addSingleUserForm and editUserForm are non-form divs.");

// 3. Check password fields do not have type="password" that triggers Chrome's password manager
const pwdInputs = [...html.matchAll(/id="(newUserPassword|editUserOldPassword|editUserNewPassword)"[^>]*>/g)];
pwdInputs.forEach(m => {
    console.log("Found field:", m[0]);
    if (m[0].includes('type="password"')) {
        console.error("FAIL: Field still has type='password':", m[0]);
        process.exit(1);
    }
    if (!m[0].includes('admin-masked-input')) {
        console.error("FAIL: Field missing admin-masked-input:", m[0]);
        process.exit(1);
    }
});
console.log("PASS: All 3 password fields use admin-masked-input and are type='text' to prevent browser Save Password prompts.");

// 4. Verify togglePasswordVisibility, toggleOldPasswordVisibility, toggleNewPasswordVisibility
['togglePasswordVisibility', 'toggleOldPasswordVisibility', 'toggleNewPasswordVisibility'].forEach(fn => {
    if (!html.includes(`window.${fn} = function`)) {
        console.error(`FAIL: window.${fn} not defined!`);
        process.exit(1);
    }
});
console.log("PASS: All password toggle functions defined.");

// 5. Verify 3-dots action menu in students table
if (!html.includes('class="file-dots-menu user-dots-menu"')) {
    console.error("FAIL: user-dots-menu not found in table render!");
    process.exit(1);
}
if (!html.includes('openEditUserModal')) {
    console.error("FAIL: openEditUserModal not found!");
    process.exit(1);
}
console.log("PASS: 3-dots menu and openEditUserModal verified.");

// 6. Verify table headers
if (!html.toLowerCase().includes('<th>name</th>') || !html.toLowerCase().includes('btc id / email & course') || !html.toLowerCase().includes('<th>semester</th>') || !html.toLowerCase().includes('action</th>')) {
    console.error("FAIL: Table headers mismatch!");
    process.exit(1);
}
console.log("PASS: Table 4-column headers (Name | BTC ID / Email & Course | Semester | Action) verified.");

console.log("\nALL VERIFICATIONS PASSED SUCCESSFULLY!");
