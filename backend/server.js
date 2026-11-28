/**
 * MandalMate Backend REST API Server (Node.js & Express)
 *
 * Install & Run:
 *   cd backend
 *   npm install
 *   npm start
 *
 * Runs on: http://localhost:3000/api/v1
 */

const express = require('express');
const cors = require('cors');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// In-Memory Database (Clean Production/Testing Ready - No Dummy Data)
const state = {
  users: {},
  currentUser: null,
  joinRequests: [],
  registeredPhones: new Set(),
  mandals: [],
  members: {},
  cycles: {},
  loans: {},
  payments: {},
};

// -----------------------------------------------------------------------------
// ROUTES
// -----------------------------------------------------------------------------

// Token Authentication Middleware
app.use((req, res, next) => {
  const auth = req.headers.authorization || '';
  if (auth.startsWith('Bearer ')) {
    const token = auth.slice(7).trim();
    if (token.startsWith('jwt_')) {
      const uid = token.slice(4);
      const user = Object.values(state.users).find((u) => u.id === uid);
      if (user) {
        state.currentUser = {
          id: user.id,
          name: user.name,
          email: user.email,
          phoneNumber: user.phoneNumber,
          role: user.role || 'MEMBER',
        };
      }
    }
  }
  next();
});

// Health check
app.get('/health', (req, res) => {
  res.json({
    status: 'online',
    appName: 'MandalMate REST API',
    businessRules: {
      baseAmount: '₹1,000 / unit',
      interestRate: '1.5% monthly on remaining principal only',
      paymentMode: 'Strictly CASH (Offline meetings)',
    },
  });
});

// Email & Password Auth
app.post('/api/v1/auth/signup', (req, res) => {
  const { name, email, password } = req.body;
  const cleanEmail = (email || '').trim().toLowerCase();
  const cleanName = (name || '').trim();

  if (!cleanName) return res.status(400).json({ error: 'Please enter your full name.' });
  if (!cleanEmail || !cleanEmail.includes('@')) return res.status(400).json({ error: 'Please enter a valid email address.' });
  if (!password || password.length < 6) return res.status(400).json({ error: 'Password must be at least 6 characters long.' });

  if (state.users[cleanEmail]) {
    return res.status(400).json({ error: 'An account with this email already exists. Please sign in.' });
  }

  const userId = `user-${Math.abs(cleanEmail.split('').reduce((a, b) => ((a << 5) - a) + b.charCodeAt(0), 0)) % 1000000}`;
  const user = {
    id: userId,
    name: cleanName,
    email: cleanEmail,
    password: password,
    role: 'MEMBER',
  };
  state.users[cleanEmail] = user;
  state.currentUser = { id: userId, name: cleanName, email: cleanEmail, role: 'MEMBER' };
  res.status(201).json({
    success: true,
    token: `jwt_${userId}`,
    user: state.currentUser,
  });
});

app.post('/api/v1/auth/signin', (req, res) => {
  const { email, password } = req.body;
  const cleanEmail = (email || '').trim().toLowerCase();

  if (!cleanEmail || !cleanEmail.includes('@')) return res.status(400).json({ error: 'Please enter your email address.' });
  if (!password) return res.status(400).json({ error: 'Please enter your password.' });

  const user = state.users[cleanEmail];
  if (!user) return res.status(401).json({ error: `No account found for ${cleanEmail}. Please Sign Up first.` });
  if (user.password !== password) return res.status(401).json({ error: 'Incorrect password. Please try again.' });

  state.currentUser = { id: user.id, name: user.name, email: user.email, role: user.role || 'MEMBER' };
  res.json({
    success: true,
    token: `jwt_${user.id}`,
    user: state.currentUser,
  });
});

app.post('/api/v1/auth/google', (req, res) => {
  const { email, name, googleId } = req.body;
  const cleanEmail = (email || '').trim().toLowerCase();
  const cleanName = (name || '').trim() || 'Google User';

  if (!cleanEmail) {
    return res.status(400).json({ error: 'Email is required for Google Sign-In.' });
  }

  let user = state.users[cleanEmail];
  if (!user) {
    const userId = `user-google-${Date.now() % 1000000}`;
    user = {
      id: userId,
      name: cleanName,
      email: cleanEmail,
      phoneNumber: '',
      role: 'MEMBER',
      authProvider: 'google',
    };
    state.users[cleanEmail] = user;
  }

  state.currentUser = {
    id: user.id,
    name: user.name,
    email: user.email,
    phoneNumber: user.phoneNumber || '',
    role: user.role || 'MEMBER',
  };
  res.json({
    success: true,
    token: `jwt_${user.id}`,
    user: state.currentUser,
  });
});

app.post('/api/v1/auth/forgot-password', (req, res) => {
  const { email } = req.body;
  const cleanEmail = (email || '').trim().toLowerCase();
  if (!cleanEmail || !cleanEmail.includes('@')) return res.status(400).json({ error: 'Please enter a valid email address.' });
  if (!state.users[cleanEmail]) return res.status(404).json({ error: `No account found matching ${cleanEmail}.` });

  res.json({
    success: true,
    message: `Password reset instructions sent to ${cleanEmail}.`,
  });
});

app.post('/api/v1/auth/apple', (req, res) => {
  const { email, name, appleUserId } = req.body;
  let cleanEmail = (email || '').trim().toLowerCase();
  const cleanName = (name || '').trim() || 'Apple User';
  const appleId = (appleUserId || '').trim();

  if (!cleanEmail && appleId) {
    cleanEmail = `apple_${appleId}@privaterelay.appleid.com`;
  }

  let user = state.users[cleanEmail];
  if (!user) {
    const userId = `user-apple-${Date.now() % 1000000}`;
    user = {
      id: userId,
      name: cleanName,
      email: cleanEmail,
      phoneNumber: '',
      role: 'MEMBER',
      authProvider: 'apple',
    };
    state.users[cleanEmail] = user;
  }

  state.currentUser = {
    id: user.id,
    name: user.name,
    email: user.email,
    phoneNumber: user.phoneNumber || '',
    role: user.role || 'MEMBER',
  };
  res.json({
    success: true,
    token: `jwt_${user.id}`,
    user: state.currentUser,
  });
});

app.post('/api/v1/auth/google', (req, res) => {
  const { email, name, googleId } = req.body;
  const cleanEmail = (email || '').trim().toLowerCase();
  const cleanName = (name || '').trim() || 'Google User';

  if (!cleanEmail) {
    return res.status(400).json({ error: 'Email is required for Google Sign-In.' });
  }

  let user = state.users[cleanEmail];
  if (!user) {
    const userId = `user-google-${Date.now() % 1000000}`;
    user = {
      id: userId,
      name: cleanName,
      email: cleanEmail,
      phoneNumber: '',
      role: 'MEMBER',
      authProvider: 'google',
    };
    state.users[cleanEmail] = user;
  }

  state.currentUser = {
    id: user.id,
    name: user.name,
    email: user.email,
    phoneNumber: user.phoneNumber || '',
    role: user.role || 'MEMBER',
  };
  res.json({
    success: true,
    token: `jwt_${user.id}`,
    user: state.currentUser,
  });
});

app.post('/api/v1/auth/resend-verification-email', (req, res) => {
  const { email } = req.body;
  res.json({
    success: true,
    message: `Verification email sent to ${email}`,
  });
});

// Auth & Users
app.post('/api/v1/auth/request-otp', (req, res) => {
  const { phoneNumber } = req.body;
  const phone = (phoneNumber || '').trim();
  const cleanPhone = phone.replace(/\s+/g, '').replace(/-/g, '');

  let matchingMember = null;
  for (const mList of Object.values(state.members)) {
    for (const m of mList) {
      if ((m.phoneNumber || '').replace(/\s+/g, '').replace(/-/g, '') === cleanPhone) {
        matchingMember = m;
        break;
      }
    }
    if (matchingMember) break;
  }

  const user = {
    id: matchingMember ? matchingMember.userId : `user-${cleanPhone.slice(-6) || 'guest'}`,
    phoneNumber: phone,
    name: matchingMember ? matchingMember.name : `Member ${cleanPhone.slice(-4) || ''}`.trim(),
  };

  state.currentUser = user;
  res.json({
    success: true,
    message: `OTP sent successfully to ${phone}`,
    otp: '123456',
    user: user,
  });
});

app.post('/api/v1/auth/verify-otp', (req, res) => {
  const { phoneNumber } = req.body;
  const phone = (phoneNumber || (state.currentUser && state.currentUser.phoneNumber) || '').trim();
  const cleanPhone = phone.replace(/\s+/g, '').replace(/-/g, '');

  if (!state.currentUser || (state.currentUser.phoneNumber || '').replace(/\s+/g, '') !== cleanPhone) {
    let matchingMember = null;
    for (const mList of Object.values(state.members)) {
      for (const m of mList) {
        if ((m.phoneNumber || '').replace(/\s+/g, '').replace(/-/g, '') === cleanPhone) {
          matchingMember = m;
          break;
        }
      }
      if (matchingMember) break;
    }
    state.currentUser = {
      id: matchingMember ? matchingMember.userId : `user-${cleanPhone.slice(-6) || 'guest'}`,
      phoneNumber: phone,
      name: matchingMember ? matchingMember.name : `Member ${cleanPhone.slice(-4) || ''}`.trim(),
    };
  }

  res.json({
    token: `token_${cleanPhone}`,
    user: state.currentUser,
  });
});

app.get('/api/v1/users/me', (req, res) => {
  res.json({ user: state.currentUser });
});

app.delete('/api/v1/users/me', (req, res) => {
  if (state.currentUser) {
    const { email, phoneNumber, id } = state.currentUser;
    if (email && state.users[email]) delete state.users[email];
    if (phoneNumber && state.registeredPhones) state.registeredPhones.delete(phoneNumber);
    for (const mandalId of Object.keys(state.members)) {
      state.members[mandalId] = state.members[mandalId].filter(m => m.userId !== id);
    }
    state.currentUser = null;
  }
  res.json({ success: true, message: 'Account deleted permanently.' });
});

app.post('/api/v1/users/me/delete', (req, res) => {
  if (state.currentUser) {
    const { email, phoneNumber, id } = state.currentUser;
    if (email && state.users[email]) delete state.users[email];
    if (phoneNumber && state.registeredPhones) state.registeredPhones.delete(phoneNumber);
    for (const mandalId of Object.keys(state.members)) {
      state.members[mandalId] = state.members[mandalId].filter(m => m.userId !== id);
    }
    state.currentUser = null;
  }
  res.json({ success: true, message: 'Account deleted permanently.' });
});

app.post('/api/v1/users/check-phone', (req, res) => {
  const { phoneNumber } = req.body;
  const isRegistered = state.registeredPhones.has(phoneNumber);
  res.json({ isRegistered });
});

app.post('/api/v1/users/change-phone/request-otp', (req, res) => {
  res.json({ success: true, otp: '123456' });
});

app.post('/api/v1/users/change-phone/verify', (req, res) => {
  const { newPhoneNumber } = req.body;
  state.currentUser.phoneNumber = newPhoneNumber;
  state.registeredPhones.add(newPhoneNumber);
  res.json({ user: state.currentUser });
});

app.post('/api/v1/users/me/complete-profile', (req, res) => {
  const { phoneNumber, name } = req.body;
  const phone = (phoneNumber || '').trim();
  let cleanDigits = phone.replace(/\D/g, '');
  if (cleanDigits.length === 12 && cleanDigits.startsWith('91')) {
    cleanDigits = cleanDigits.substring(2);
  }

  if (cleanDigits.length !== 10 || !['6', '7', '8', '9'].includes(cleanDigits[0])) {
    return res.status(400).json({ error: 'Please enter a valid 10-digit mobile number (e.g. 98765 43210).' });
  }

  const formattedPhone = `+91 ${cleanDigits.substring(0, 5)} ${cleanDigits.substring(5)}`;
  if (state.currentUser) {
    state.currentUser.phoneNumber = formattedPhone;
    if (name) state.currentUser.name = name.trim();
    if (state.currentUser.email && state.users[state.currentUser.email]) {
      state.users[state.currentUser.email].phoneNumber = formattedPhone;
      if (name) state.users[state.currentUser.email].name = name.trim();
    }
    state.registeredPhones.add(formattedPhone);
  }
  res.json({
    success: true,
    message: 'Profile updated successfully.',
    user: state.currentUser,
  });
});

app.post('/api/v1/users/me/update-profile', (req, res) => {
  if (!state.currentUser) return res.status(401).json({ error: 'Unauthorized' });
  const name = (req.body.name || '').trim();
  if (!name) return res.status(400).json({ error: 'Name cannot be empty.' });

  state.currentUser.name = name;
  const email = state.currentUser.email;
  if (email && state.users[email]) {
    state.users[email].name = name;
  }
  const userId = state.currentUser.id;
  for (const mList of Object.values(state.members)) {
    for (const mem of mList) {
      if (mem.userId === userId || mem.phoneNumber === state.currentUser.phoneNumber) {
        mem.name = name;
      }
    }
  }
  res.json({
    success: true,
    message: 'Profile name updated successfully.',
    user: state.currentUser,
  });
});

// Web Landing Page for Shared Mandal Link
app.get('/join', (req, res) => {
  const code = (req.query.code || '').trim().toUpperCase();
  const target = state.mandals.find((m) => m.inviteCode.toUpperCase() === code);
  const mName = target ? target.name : 'Bachat Mandal';
  const unitAmt = target ? `₹${target.baseUnitAmount.toLocaleString()}` : '₹1,000';

  res.send(`<!DOCTYPE html>
<html lang="gu">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Join ${mName} on MandalMate</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #0E3B2E; color: #fff; margin: 0; padding: 20px; text-align: center; }
    .card { background: #fff; color: #1F2937; border-radius: 20px; padding: 32px 24px; max-width: 400px; margin: 30px auto; box-shadow: 0 12px 30px rgba(0,0,0,0.25); }
    .logo { width: 76px; height: 76px; background: #0E3B2E; border-radius: 50%; margin: 0 auto 16px; display: flex; align-items: center; justify-content: center; font-size: 34px; }
    h1 { font-size: 24px; margin: 0 0 6px; color: #0E3B2E; }
    .sub { font-size: 14px; color: #6B7280; margin: 0 0 18px; }
    .info-pill { display: inline-block; background: #E8F5E9; color: #0E3B2E; padding: 6px 14px; border-radius: 20px; font-weight: 600; font-size: 13px; margin-bottom: 20px; }
    .code-box { background: #F3F4F6; border: 2px dashed #0E3B2E; padding: 14px; border-radius: 12px; font-weight: bold; font-size: 22px; letter-spacing: 2px; color: #0E3B2E; margin-bottom: 24px; }
    .btn { display: block; width: 100%; box-sizing: border-box; background: #0E3B2E; color: #fff; text-decoration: none; padding: 14px; border-radius: 12px; font-weight: 600; font-size: 16px; margin-bottom: 12px; }
    .btn-sec { background: #F3F4F6; color: #374151; border: 1px solid #D1D5DB; }
  </style>
</head>
<body>
  <div class="card">
    <div class="logo">👥</div>
    <h1>${mName}</h1>
    <div class="sub">બચત મંડળ આમંત્રણ (Mandal Invitation)</div>
    <div class="info-pill">${unitAmt} / મહિને પ્રતિ નામ</div>
    <div class="code-box">${code}</div>
    <a class="btn" href="mandalmate://join?code=${code}">Open in MandalMate App</a>
    <a class="btn btn-sec" href="https://play.google.com/store/apps/details?id=com.mandalmate.app">Get on Google Play Store</a>
    <a class="btn btn-sec" href="https://apps.apple.com/app/mandalmate/id674000000">Get on App Store</a>
  </div>
  <script>
    if (/Android|iPhone|iPad/i.test(navigator.userAgent)) {
      setTimeout(function() {
        window.location.href = "mandalmate://join?code=${code}";
      }, 300);
    }
  </script>
</body>
</html>`);
});

// Mandal Preview
app.get('/api/v1/mandals/preview', (req, res) => {
  const code = (req.query.code || '').trim().toUpperCase();
  const target = state.mandals.find((m) => m.inviteCode.toUpperCase() === code);
  if (!target) return res.status(404).json({ error: `Mandal not found with code '${code}'` });
  res.json({
    mandal: {
      id: target.id,
      name: target.name,
      baseUnitAmount: target.baseUnitAmount,
      monthlyInterestRate: target.monthlyInterestRate,
      defaultMeetingDay: target.defaultMeetingDay,
      totalUnits: target.totalUnits,
      memberCount: target.memberCount,
      inviteCode: target.inviteCode,
      isOngoing: target.isOngoing || false,
      currentCycleNumber: target.currentCycleNumber || 1,
    },
  });
});

// Mandals
app.get('/api/v1/mandals', (req, res) => {
  if (!state.currentUser) return res.json({ mandals: [] });
  const userId = state.currentUser.id;
  const userMandals = state.mandals.filter((m) => {
    const mMembers = state.members[m.id] || [];
    return m.creatorUserId === userId || mMembers.some((mem) => mem.userId === userId);
  });
  res.json({ mandals: userMandals });
});

app.get('/api/v1/mandals/:id', (req, res) => {
  const mandal = state.mandals.find((m) => m.id === req.params.id);
  if (!mandal) return res.status(404).json({ error: 'Mandal not found' });
  res.json({ mandal });
});

app.post('/api/v1/mandals', (req, res) => {
  if (!state.currentUser) return res.status(401).json({ error: 'Unauthorized' });
  const {
    name,
    baseUnitAmount,
    monthlyInterestRate,
    defaultMeetingDay,
    adminUnits,
    isOngoing,
    startedAt,
    currentCycleNumber,
    previousCollectedPool,
    previousInterestEarned,
    existingMembers,
  } = req.body;

  const newId = `mandal-${state.mandals.length + 1}`;
  const code = 'MM-' + Math.random().toString(36).substring(2, 7).toUpperCase();

  const base = Number(baseUnitAmount) || 1000.0;
  const rate = Number(monthlyInterestRate) || 1.5;
  const day = Number(defaultMeetingDay) || 10;
  const admUnits = Number(adminUnits) || 5;
  const isOng = Boolean(isOngoing);
  const cycleNum = isOng ? Number(currentCycleNumber) || 1 : 1;
  const prevPool = isOng ? Number(previousCollectedPool) || 0.0 : 0.0;
  const prevInterest = isOng ? Number(previousInterestEarned) || 0.0 : 0.0;

  let totalUnits = admUnits;
  let memberCount = 1;
  let totalActiveLoans = 0.0;

  const membersList = [
    {
      id: `mem-${newId}-1`,
      mandalId: newId,
      userId: state.currentUser.id,
      name: `${state.currentUser.name} (Admin)`,
      phoneNumber: state.currentUser.phoneNumber || '',
      unitsCount: admUnits,
      role: 'ADMIN',
      joinedAt: startedAt || new Date().toISOString(),
      activeLoanPrincipal: 0.0,
    },
  ];

  const loansList = [];
  if (Array.isArray(existingMembers)) {
    for (const em of existingMembers) {
      const eName = (em.name || '').trim();
      if (!eName) continue;
      const eUnits = Number(em.unitsCount) || 1;
      const eLoan = Number(em.activeLoanPrincipal) || 0.0;
      const ePhone = (em.phoneNumber || '').trim();
      const memId = `mem-${newId}-${membersList.length + 1}`;
      membersList.push({
        id: memId,
        mandalId: newId,
        userId: `user-ext-${newId}-${membersList.length}`,
        name: eName,
        phoneNumber: ePhone,
        unitsCount: eUnits,
        role: 'MEMBER',
        joinedAt: startedAt || new Date().toISOString(),
        activeLoanPrincipal: eLoan,
      });
      totalUnits += eUnits;
      memberCount += 1;
      if (eLoan > 0) {
        totalActiveLoans += eLoan;
        loansList.push({
          id: `loan-${newId}-${loansList.length + 1}`,
          mandalId: newId,
          memberId: memId,
          memberName: eName,
          principalAmount: eLoan,
          remainingPrincipal: eLoan,
          monthlyInterestRate: rate,
          disbursedDate: startedAt || new Date().toISOString(),
          status: 'ACTIVE',
        });
      }
    }
  }

  const mandal = {
    id: newId,
    name: name || 'New Bachat Mandal',
    creatorUserId: state.currentUser.id,
    baseUnitAmount: base,
    monthlyInterestRate: rate,
    defaultMeetingDay: day,
    inviteCode: code,
    status: 'ACTIVE',
    totalUnits,
    memberCount,
    totalPoolCollected: prevPool,
    totalActiveLoans,
    totalInterestEarned: prevInterest,
    isOngoing: isOng,
    startedAt: startedAt || null,
    currentCycleNumber: cycleNum,
    previousCollectedPool: prevPool,
    previousInterestEarned: prevInterest,
  };

  state.mandals.unshift(mandal);
  state.members[newId] = membersList;
  state.loans[newId] = loansList;
  state.cycles[newId] = {
    id: `cycle-${newId}-${cycleNum}`,
    mandalId: newId,
    cycleNumber: cycleNum,
    scheduledDate: new Date(Date.now() + 15 * 86400000).toISOString(),
    multiplier: 1,
    status: 'OPEN',
    totalExpected: totalUnits * base,
    totalCollected: 0.0,
    notes: `Cycle ${cycleNum} collection.`,
  };

  res.status(201).json({ mandal });
});

// Add Existing Member to Mandal
app.post('/api/v1/mandals/:id/members/add-existing', (req, res) => {
  const mandalId = req.params.id;
  const target = state.mandals.find((m) => m.id === mandalId);
  if (!target) return res.status(404).json({ error: 'Mandal not found' });

  const { name, phoneNumber, unitsCount, activeLoanPrincipal } = req.body;
  const cleanName = (name || '').trim();
  if (!cleanName) return res.status(400).json({ error: 'Member name is required.' });

  const units = Number(unitsCount) || 1;
  const loan = Number(activeLoanPrincipal) || 0.0;
  const phone = (phoneNumber || '').trim();

  if (!state.members[mandalId]) state.members[mandalId] = [];
  const memList = state.members[mandalId];
  const memId = `mem-${mandalId}-${memList.length + 1}`;

  const newMem = {
    id: memId,
    mandalId,
    userId: `user-ext-${mandalId}-${memList.length}`,
    name: cleanName,
    phoneNumber: phone,
    unitsCount: units,
    role: 'MEMBER',
    joinedAt: new Date().toISOString(),
    activeLoanPrincipal: loan,
  };

  memList.push(newMem);
  target.totalUnits = (target.totalUnits || 0) + units;
  target.memberCount = (target.memberCount || 0) + 1;

  if (loan > 0) {
    target.totalActiveLoans = (target.totalActiveLoans || 0) + loan;
    if (!state.loans[mandalId]) state.loans[mandalId] = [];
    state.loans[mandalId].push({
      id: `loan-${mandalId}-${state.loans[mandalId].length + 1}`,
      mandalId,
      memberId: memId,
      memberName: cleanName,
      principalAmount: loan,
      remainingPrincipal: loan,
      monthlyInterestRate: target.monthlyInterestRate || 1.5,
      disbursedDate: new Date().toISOString(),
      status: 'ACTIVE',
    });
  }

  res.status(201).json({ member: newMem });
});

// Join Mandal by Code (Approval Request Workflow)
app.post('/api/v1/mandals/join-by-code', (req, res) => {
  if (!state.currentUser) return res.status(401).json({ error: 'Unauthorized' });
  const { inviteCode, unitsCount } = req.body;
  const target = state.mandals.find(
    (m) => m.inviteCode.toUpperCase() === (inviteCode || '').toUpperCase().trim()
  );
  if (!target) return res.status(404).json({ error: `Invalid invite code '${inviteCode}'. Please check with your Mandal Admin.` });

  const mId = target.id;
  const units = Number(unitsCount) || 1;
  const userId = state.currentUser.id;
  const userName = state.currentUser.name || 'Member';
  const userEmail = state.currentUser.email || '';

  // Case 1: Already active member
  const isMember = (state.members[mId] || []).some((m) => m.userId === userId);
  if (isMember) {
    return res.json({
      status: 'ALREADY_MEMBER',
      message: `You are already an active member of '${target.name}'.`,
      mandal: target,
    });
  }

  // Case 2: Already submitted pending request
  const pendingReq = state.joinRequests.find(
    (r) => r.mandalId === mId && r.userId === userId && r.status === 'PENDING'
  );
  if (pendingReq) {
    return res.json({
      status: 'ALREADY_REQUESTED',
      message: `Your request to join '${target.name}' is already pending Admin approval.`,
      request: pendingReq,
      mandal: target,
    });
  }

  // Case 3: Previous request was REJECTED -> Resend
  const rejectedReq = state.joinRequests.find(
    (r) => r.mandalId === mId && r.userId === userId && r.status === 'REJECTED'
  );
  if (rejectedReq) {
    rejectedReq.status = 'PENDING';
    rejectedReq.unitsCount = units;
    rejectedReq.createdAt = new Date().toISOString();
    return res.json({
      status: 'PENDING',
      message: `Join request resent to '${target.name}' Admin for approval.`,
      request: rejectedReq,
      mandal: target,
    });
  }

  // Case 4: Fresh request
  const newReq = {
    id: `req-${state.joinRequests.length + 1}`,
    mandalId: mId,
    mandalName: target.name,
    userId,
    userName,
    userEmail,
    unitsCount: units,
    status: 'PENDING',
    createdAt: new Date().toISOString(),
  };
  state.joinRequests.push(newReq);

  res.status(201).json({
    status: 'PENDING',
    message: `Join request sent to '${target.name}' Admin successfully! You will be added once approved.`,
    request: newReq,
    mandal: target,
  });
});

// Admin: Get Join Requests for a Mandal
app.get('/api/v1/mandals/:id/join-requests', (req, res) => {
  const mandalId = req.params.id;
  const requests = state.joinRequests.filter((r) => r.mandalId === mandalId);
  res.json({ requests });
});

// User: Get My Join Requests
app.get('/api/v1/users/me/join-requests', (req, res) => {
  if (!state.currentUser) return res.json({ requests: [] });
  const requests = state.joinRequests.filter((r) => r.userId === state.currentUser.id);
  res.json({ requests });
});

// Admin: Respond to Join Request (ACCEPT / REJECT)
app.post('/api/v1/mandals/:id/join-requests/:requestId/respond', (req, res) => {
  const { id: mandalId, requestId } = req.params;
  const { action, unitsCount } = req.body;

  const reqItem = state.joinRequests.find((r) => r.id === requestId);
  if (!reqItem) return res.status(404).json({ error: 'Join request not found.' });

  if (action === 'ACCEPT') {
    reqItem.status = 'ACCEPTED';
    const approvedUnits = unitsCount ? Number(unitsCount) : reqItem.unitsCount;
    reqItem.unitsCount = approvedUnits;

    const newMember = {
      id: `mem-${mandalId}-${(state.members[mandalId] || []).length + 1}`,
      mandalId,
      userId: reqItem.userId,
      name: reqItem.userName,
      phoneNumber: reqItem.userEmail,
      unitsCount: approvedUnits,
      role: 'MEMBER',
      joinedAt: new Date().toISOString(),
      activeLoanPrincipal: 0.0,
    };

    if (!state.members[mandalId]) state.members[mandalId] = [];
    state.members[mandalId].push(newMember);

    const mandal = state.mandals.find((m) => m.id === mandalId);
    if (mandal) {
      mandal.totalUnits += approvedUnits;
      mandal.memberCount += 1;
    }

    res.json({
      success: true,
      message: `Approved ${reqItem.userName} with ${approvedUnits} unit(s)!`,
      request: reqItem,
    });
  } else {
    reqItem.status = 'REJECTED';
    res.json({
      success: true,
      message: `Join request for ${reqItem.userName} rejected.`,
      request: reqItem,
    });
  }
});

// Members
app.get('/api/v1/mandals/:id/members', (req, res) => {
  res.json({ members: state.members[req.params.id] || [] });
});

// Cycles
app.get('/api/v1/mandals/:id/cycles/current', (req, res) => {
  const cycle = state.cycles[req.params.id] || {
    id: `cycle-${req.params.id}-1`,
    mandalId: req.params.id,
    cycleNumber: 1,
    scheduledDate: new Date().toISOString(),
    multiplier: 1,
    status: 'OPEN',
    totalExpected: 25000.0,
    totalCollected: 0.0,
    notes: 'Standard collection cycle.',
  };
  res.json({ cycle });
});

app.patch('/api/v1/mandals/:id/cycles/:cycleId/reschedule', (req, res) => {
  const cycle = state.cycles[req.params.id];
  if (!cycle) return res.status(404).json({ error: 'Cycle not found' });
  const { newMeetingDate, multiplier, notes } = req.body;
  if (newMeetingDate) cycle.scheduledDate = newMeetingDate;
  if (multiplier !== undefined) cycle.multiplier = Number(multiplier);
  if (notes !== undefined) cycle.notes = notes;
  res.json({ cycle });
});

// Record Payment
app.post('/api/v1/mandals/:id/cycles/:cycleId/record-payment', (req, res) => {
  const { id: mandalId, cycleId } = req.params;
  const { memberId, contributionAmount, loanInterestAmount, loanPrincipalRepaid, remarks } = req.body;

  const contrib = Number(contributionAmount) || 0;
  const interest = Number(loanInterestAmount) || 0;
  const principal = Number(loanPrincipalRepaid) || 0;

  const mandal = state.mandals.find((m) => m.id === mandalId);
  if (mandal) {
    mandal.totalPoolCollected += contrib;
    mandal.totalInterestEarned += interest;
    mandal.totalActiveLoans = Math.max(0, mandal.totalActiveLoans - principal);
  }

  const mem = (state.members[mandalId] || []).find((m) => m.id === memberId);
  if (mem && principal > 0) {
    mem.activeLoanPrincipal = Math.max(0, mem.activeLoanPrincipal - principal);
  }

  const payment = {
    id: `pay-${Date.now()}`,
    mandalId,
    cycleId,
    memberId,
    memberName: mem ? mem.name : 'Member',
    contributionAmount: contrib,
    loanInterestAmount: interest,
    loanPrincipalRepaid: principal,
    paymentMode: 'CASH',
    paidAt: new Date().toISOString(),
    status: 'CONFIRMED',
    remarks: remarks || 'Cash payment',
  };

  if (!state.payments[cycleId]) state.payments[cycleId] = [];
  state.payments[cycleId].unshift(payment);

  res.status(201).json({ payment });
});

// Loans
app.get('/api/v1/mandals/:id/loans', (req, res) => {
  res.json({ loans: state.loans[req.params.id] || [] });
});

app.post('/api/v1/mandals/:id/loans/disburse', (req, res) => {
  const mandalId = req.params.id;
  const { memberId, amount, monthlyInterestRate, disbursedDate } = req.body;
  const numAmount = Number(amount) || 0;
  const rate = Number(monthlyInterestRate) || 1.5;

  const mem = (state.members[mandalId] || []).find((m) => m.id === memberId);
  if (mem) {
    mem.activeLoanPrincipal = (mem.activeLoanPrincipal || 0) + numAmount;
  }

  const mandal = state.mandals.find((m) => m.id === mandalId);
  if (mandal) mandal.totalActiveLoans += numAmount;

  const loan = {
    id: `loan-${Date.now()}`,
    mandalId,
    memberId,
    memberName: mem ? mem.name : 'Member',
    originalPrincipal: numAmount,
    remainingPrincipal: numAmount,
    monthlyInterestRate: rate,
    disbursedDate: disbursedDate || new Date().toISOString(),
    status: 'ACTIVE',
  };

  if (!state.loans[mandalId]) state.loans[mandalId] = [];
  state.loans[mandalId].push(loan);

  res.status(201).json({ loan });
});

app.post('/api/v1/mandals/:id/loans/:loanId/repay', (req, res) => {
  const { id: mandalId, loanId } = req.params;
  const { principalRepaid, interestRepaid } = req.body;
  const p = Number(principalRepaid) || 0;
  const i = Number(interestRepaid) || 0;

  const loan = (state.loans[mandalId] || []).find((l) => l.id === loanId);
  if (!loan) return res.status(404).json({ error: 'Loan not found' });

  loan.remainingPrincipal = Math.max(0, loan.remainingPrincipal - p);
  if (loan.remainingPrincipal === 0) loan.status = 'CLOSED';

  const mandal = state.mandals.find((m) => m.id === mandalId);
  if (mandal) {
    mandal.totalActiveLoans = Math.max(0, mandal.totalActiveLoans - p);
    mandal.totalInterestEarned += i;
  }

  const mem = (state.members[mandalId] || []).find((m) => m.id === loan.memberId);
  if (mem) {
    mem.activeLoanPrincipal = Math.max(0, (mem.activeLoanPrincipal || 0) - p);
  }

  res.json({ loan });
});

// Member Personal Dues
app.get('/api/v1/mandals/:id/my-dues', (req, res) => {
  const mandalId = req.params.id;
  const mandal = state.mandals.find((m) => m.id === mandalId) || { baseUnitAmount: 1000.0 };
  const cycle = state.cycles[mandalId] || { multiplier: 1, scheduledDate: '2026-12-10T00:00:00.000Z' };

  const members = state.members[mandalId] || [];
  const currentMember = members.find((m) => state.currentUser && m.userId === state.currentUser.id);
  const userLoans = currentMember ? (state.loans[mandalId] || []).filter((l) => l.memberId === currentMember.id) : [];

  // Strictly 1.5% interest on remaining principal
  const interestDue = userLoans.reduce((sum, l) => sum + l.remainingPrincipal * (l.monthlyInterestRate / 100.0), 0);
  const unitsCount = currentMember ? currentMember.unitsCount : 0;
  const contributionDue = unitsCount * mandal.baseUnitAmount * (cycle.multiplier || 1);

  res.json({
    dues: {
      mandalId,
      memberId: currentMember ? currentMember.id : '',
      unitsCount,
      baseAmountPerUnit: mandal.baseUnitAmount,
      multiplier: cycle.multiplier || 1,
      contributionDue,
      loanInterestDue: interestDue,
      activeLoans: userLoans,
      nextMeetingDate: cycle.scheduledDate,
      meetingNotice: cycle.notes,
    },
  });
});

// Final Settlement
app.get('/api/v1/mandals/:id/settlement-preview', (req, res) => {
  const mandalId = req.params.id;
  const mandal = state.mandals.find((m) => m.id === mandalId);
  if (!mandal) return res.status(404).json({ error: 'Mandal not found' });

  const members = state.members[mandalId] || [];
  const totalUnits = members.reduce((sum, m) => sum + m.unitsCount, 0) || mandal.totalUnits || 1;
  const grandTotal = mandal.totalPoolCollected + mandal.totalInterestEarned;
  const payoutPerUnit = grandTotal / totalUnits;

  const shares = members.map((mem) => {
    const gross = mem.unitsCount * payoutPerUnit;
    const net = Math.max(0, gross - (mem.activeLoanPrincipal || 0));
    return {
      memberId: mem.id,
      memberName: mem.name,
      unitsCount: mem.unitsCount,
      grossPayout: gross,
      outstandingLoanDeduction: mem.activeLoanPrincipal || 0,
      netPayout: net,
    };
  });

  res.json({
    settlement: {
      mandalId,
      mandalName: mandal.name,
      completedCyclesCount: 36,
      totalPrincipalPool: mandal.totalPoolCollected,
      totalInterestPool: mandal.totalInterestEarned,
      grandTotalPool: grandTotal,
      totalUnits,
      payoutPerUnit,
      shares,
    },
  });
});

app.listen(PORT, () => {
  console.log(`🚀 MandalMate Node.js API server running on port ${PORT}`);
  console.log(` • Local URL: http://localhost:${PORT}/api/v1`);
});
