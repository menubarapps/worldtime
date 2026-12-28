// Shared time zone helpers for the tools. Everything runs in the browser; nothing is sent anywhere.
var TZ = (function () {
  var LOCAL = Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
  // Curated short names, the same as the World Time app and homepage: [standard, daylight].
  var CURATED = {
    'Asia/Tokyo': ['JST', 'JST'], 'Asia/Seoul': ['KST', 'KST'], 'Asia/Kolkata': ['IST', 'IST'], 'Asia/Calcutta': ['IST', 'IST'],
    'Asia/Jerusalem': ['IST', 'IDT'], 'Asia/Hong_Kong': ['HKT', 'HKT'], 'Asia/Shanghai': ['CST', 'CST'], 'Asia/Taipei': ['CST', 'CST'],
    'Asia/Singapore': ['SGT', 'SGT'], 'Asia/Manila': ['PHT', 'PHT'], 'Asia/Bangkok': ['ICT', 'ICT'], 'Asia/Ho_Chi_Minh': ['ICT', 'ICT'],
    'Asia/Jakarta': ['WIB', 'WIB'], 'Asia/Karachi': ['PKT', 'PKT'], 'Asia/Dubai': ['GST', 'GST'], 'Asia/Kathmandu': ['NPT', 'NPT'],
    'Asia/Dhaka': ['BST', 'BST'], 'Europe/Moscow': ['MSK', 'MSK'], 'Europe/Istanbul': ['TRT', 'TRT'], 'Africa/Johannesburg': ['SAST', 'SAST'],
    'Africa/Lagos': ['WAT', 'WAT'], 'Africa/Nairobi': ['EAT', 'EAT'], 'Africa/Cairo': ['EET', 'EEST'], 'America/Sao_Paulo': ['BRT', 'BRT'],
    'America/Argentina/Buenos_Aires': ['ART', 'ART'], 'America/Buenos_Aires': ['ART', 'ART'], 'America/Mexico_City': ['CST', 'CST'],
    'America/Bogota': ['COT', 'COT'], 'America/Lima': ['PET', 'PET'], 'America/Santiago': ['CLT', 'CLST'], 'America/Halifax': ['AT', 'AT'],
    'America/St_Johns': ['NT', 'NT'], 'America/Phoenix': ['MST', 'MST'], 'Australia/Sydney': ['AEST', 'AEDT'], 'Australia/Melbourne': ['AEST', 'AEDT'],
    'Australia/Hobart': ['AEST', 'AEDT'], 'Australia/Brisbane': ['AEST', 'AEST'], 'Australia/Adelaide': ['ACST', 'ACDT'],
    'Australia/Darwin': ['ACST', 'ACST'], 'Australia/Perth': ['AWST', 'AWST'], 'Pacific/Auckland': ['NZST', 'NZDT'], 'Pacific/Honolulu': ['HST', 'HST']
  };
  // Big cities that aren't zone names themselves.
  var CITIES = {
    'San Francisco': 'America/Los_Angeles', 'Seattle': 'America/Los_Angeles', 'San Diego': 'America/Los_Angeles', 'Las Vegas': 'America/Los_Angeles', 'Austin': 'America/Chicago', 'Dallas': 'America/Chicago',
    'Houston': 'America/Chicago', 'Boston': 'America/New_York', 'Washington DC': 'America/New_York', 'Miami': 'America/New_York', 'Atlanta': 'America/New_York', 'Philadelphia': 'America/New_York',
    'Montreal': 'America/Toronto', 'Ottawa': 'America/Toronto', 'Rio de Janeiro': 'America/Sao_Paulo', 'Edinburgh': 'Europe/London', 'Manchester': 'Europe/London', 'Munich': 'Europe/Berlin', 'Hamburg': 'Europe/Berlin',
    'Frankfurt': 'Europe/Berlin', 'Barcelona': 'Europe/Madrid', 'Milan': 'Europe/Rome', 'Geneva': 'Europe/Zurich', 'Krakow': 'Europe/Warsaw', 'Mumbai': 'Asia/Kolkata', 'Delhi': 'Asia/Kolkata', 'Bangalore': 'Asia/Kolkata',
    'Hyderabad': 'Asia/Kolkata', 'Chennai': 'Asia/Kolkata', 'Beijing': 'Asia/Shanghai', 'Shenzhen': 'Asia/Shanghai', 'Osaka': 'Asia/Tokyo', 'Hanoi': 'Asia/Ho_Chi_Minh', 'Ho Chi Minh City': 'Asia/Ho_Chi_Minh', 'Saigon': 'Asia/Ho_Chi_Minh', 'Calgary': 'America/Edmonton', 'Quebec City': 'America/Toronto', 'Abu Dhabi': 'Asia/Dubai', 'Tel Aviv': 'Asia/Jerusalem',
    'Islamabad': 'Asia/Karachi', 'Cape Town': 'Africa/Johannesburg', 'Canberra': 'Australia/Sydney', 'Wellington': 'Pacific/Auckland'
  };
  // Browsers still list some zones under old names. Show the current ones.
  var RENAMED = {
    'Asia/Calcutta': 'Asia/Kolkata', 'Europe/Kiev': 'Europe/Kyiv', 'Asia/Katmandu': 'Asia/Kathmandu', 'Asia/Rangoon': 'Asia/Yangon', 'Asia/Saigon': 'Asia/Ho_Chi_Minh', 'America/Godthab': 'America/Nuuk',
    'Atlantic/Faeroe': 'Atlantic/Faroe', 'America/Buenos_Aires': 'America/Argentina/Buenos_Aires', 'Africa/Asmera': 'Africa/Asmara', 'Pacific/Truk': 'Pacific/Chuuk', 'Pacific/Ponape': 'Pacific/Pohnpei', 'Pacific/Enderbury': 'Pacific/Kanton'
  };
  function modern(id) { return RENAMED[id] && valid(RENAMED[id]) ? RENAMED[id] : id; }
  function plain(s) { return String(s).trim().toLowerCase().replace(/_/g, ' ').normalize('NFD').replace(/[\u0300-\u036f]/g, ''); }
  function valid(id) { try { new Intl.DateTimeFormat('en-US', { timeZone: id }); return true; } catch (e) { return false; } }
  function isUTC(id) { return /^(UTC|GMT|Etc\/(UTC|GMT|UCT|Zulu|Universal))$/.test(id); }
  LOCAL = modern(LOCAL);
  function city(id) { return isUTC(id) ? 'UTC' : id.split('/').pop().replace(/_/g, ' '); }
  var ZONES = [{ name: 'UTC', id: 'UTC' }];
  ((Intl.supportedValuesOf && Intl.supportedValuesOf('timeZone')) || [LOCAL, 'America/New_York', 'America/Chicago', 'America/Denver', 'America/Los_Angeles', 'Europe/London', 'Europe/Berlin', 'Asia/Kolkata', 'Asia/Shanghai', 'Asia/Tokyo', 'Australia/Sydney'])
    
    .map(modern).forEach(function (id) { if (!/^(UTC|GMT|Etc\/)/.test(id)) ZONES.push({ name: city(id), id: id }); });
  Object.keys(CITIES).forEach(function (n) { if (valid(CITIES[n])) ZONES.push({ name: n, id: CITIES[n] }); });
  if (!ZONES.some(function (z) { return z.id === LOCAL; })) ZONES.push({ name: city(LOCAL), id: LOCAL });
  ZONES.sort(function (a, b) { return a.name < b.name ? -1 : a.name > b.name ? 1 : 0; });
  function label(z) { return z.id === 'UTC' ? 'UTC' : z.name + ' (' + z.id + ')'; }
  function find(q) {
    q = plain(q);
    if (!q) return null;
    if (/^(utc|gmt|zulu|z)$/.test(q)) return { name: 'UTC', id: 'UTC' };
    var tests = [function (z) { return plain(label(z)) === q; }, function (z) { return plain(z.name) === q; }, function (z) { return plain(z.id) === q; }, function (z) { return plain(z.name).indexOf(q) === 0; }];
    for (var i = 0; i < tests.length; i++) { var hit = ZONES.filter(tests[i])[0]; if (hit) return { name: hit.name, id: hit.id }; }
    return null;
  }

  var fcache = {};
  function fmt(ms, id, o) {
    var k = id + JSON.stringify(o);
    if (!fcache[k]) { var c = {}; for (var p in o) c[p] = o[p]; c.timeZone = id; fcache[k] = new Intl.DateTimeFormat(o.locale || undefined, c); }
    return fcache[k].format(ms);
  }
  var pcache = {};
  // A zone's wall-clock time, written as if it were UTC.
  function wall(id, ms) {
    var f = pcache[id] || (pcache[id] = new Intl.DateTimeFormat('en-US', { timeZone: id, hourCycle: 'h23', calendar: 'gregory', numberingSystem: 'latn', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric', second: 'numeric' })), p = {};
    f.formatToParts(ms).forEach(function (x) { p[x.type] = +x.value; });
    return Date.UTC(p.year, p.month - 1, p.day, p.hour % 24, p.minute, p.second);
  }
  function offset(id, ms) { return Math.round((wall(id, ms) - Math.floor(ms / 1000) * 1000) / 6e4); }
  // Wall-clock time in a zone → the instant. A time skipped by a clock change moves forward, as calendars do.
  function toInstant(id, w) {
    var a = w - offset(id, w) * 6e4, b = w - offset(id, a) * 6e4;
    if (wall(id, b) === w) return b;
    if (wall(id, a) === w) return a;
    return Math.max(a, b);
  }
  function parse(date, time) {
    var d = /^(\d{4})-(\d\d)-(\d\d)$/.exec(date), t = /^(\d\d):(\d\d)(?::(\d\d))?/.exec(time);
    return d && t ? Date.UTC(+d[1], d[2] - 1, +d[3], +t[1], +t[2], +(t[3] || 0)) : NaN;
  }
  function dateValue(w) { return new Date(w).toISOString().slice(0, 10); }
  function timeValue(w, sec) { return new Date(w).toISOString().slice(11, sec ? 19 : 16); }
  function named(id, ms, loc, style) {
    var p = new Intl.DateTimeFormat(loc, { timeZone: id, timeZoneName: style }).formatToParts(ms).filter(function (x) { return x.type === 'timeZoneName'; })[0];
    return p ? p.value : '';
  }
  function offsetLabel(min) {
    if (!min) return 'UTC';
    var a = Math.abs(min);
    return 'UTC' + (min < 0 ? '\u2212' : '+') + Math.floor(a / 60) + (a % 60 ? ':' + String(a % 60).padStart(2, '0') : '');
  }
  function abbr(id, ms) {
    if (isUTC(id)) return 'UTC';
    var y = new Date(ms).getUTCFullYear(), std = Math.min(offset(id, Date.UTC(y, 0, 1)), offset(id, Date.UTC(y, 6, 1)));
    if (CURATED[id]) return CURATED[id][offset(id, ms) > std ? 1 : 0];
    try {
      var g = named(id, ms, 'en-US', 'shortGeneric'); if (/^[A-Z]{1,4}$/.test(g)) return g;
      var s = named(id, ms, 'en-GB', 'short'); if (/^[A-Z]{1,5}$/.test(s)) return s;
    } catch (e) {}
    return offsetLabel(offset(id, ms));
  }
  function copy(btn, text) {
    var was = btn.dataset.label || (btn.dataset.label = btn.textContent);
    function done(m) { btn.textContent = m; clearTimeout(btn._t); btn._t = setTimeout(function () { btn.textContent = was; }, 1400); }
    (navigator.clipboard ? navigator.clipboard.writeText(text) : Promise.reject()).then(function () { done('Copied'); }, function () { window.prompt('Copy this:', text); });
  }
  // Turns a text input into a city picker backed by a shared <datalist>.
  function picker(input, start, onChange) {
    var list = document.getElementById('tzlist');
    if (!list) {
      list = document.createElement('datalist'); list.id = 'tzlist';
      ZONES.forEach(function (z) { var o = document.createElement('option'); o.value = label(z); list.appendChild(o); });
      document.body.appendChild(list);
    }
    input.setAttribute('list', 'tzlist'); input.autocomplete = 'off'; input.spellcheck = false;
    var cur = start;
    if (cur) input.value = label(cur);
    input.addEventListener('focus', function () { input.select(); });
    input.addEventListener('change', function () {
      var z = find(input.value);
      input.setAttribute('aria-invalid', z ? 'false' : 'true');
      var m = input.parentNode.querySelector('.field__err');
      if (!m) { m = document.createElement('p'); m.className = 'field__err'; m.setAttribute('role', 'status'); input.parentNode.appendChild(m); }
      m.textContent = z || !input.value ? '' : 'City not found. Try a bigger city nearby.';
      if (z) { cur = z; input.value = label(z); onChange(z); }
    });
    return function () { return cur; };
  }
  return { LOCAL: LOCAL, local: { name: city(LOCAL), id: LOCAL }, valid: valid, city: city, find: find, label: label, fmt: fmt, wall: wall, offset: offset, toInstant: toInstant, parse: parse, dateValue: dateValue, timeValue: timeValue, abbr: abbr, offsetLabel: offsetLabel, copy: copy, picker: picker };
})();
