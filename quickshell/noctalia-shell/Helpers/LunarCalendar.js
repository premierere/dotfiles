.pragma library

/*
 * Thuật toán tính Âm lịch Việt Nam (Hồ Ngọc Đức)
 * Múi giờ chuẩn: GMT+7 (Việt Nam)
 */

var PI = Math.PI;

function INT(d) {
    return Math.floor(d);
}

function jdFromDate(dd, mm, yy) {
    var a = INT((14 - mm) / 12);
    var y = yy + 4800 - a;
    var m = mm + 12 * a - 3;
    var jd = dd + INT((153 * m + 2) / 5) + 365 * y + INT(y / 4) - INT(y / 100) + INT(y / 400) - 32045;
    if (jd < 2299161) {
        jd = dd + INT((153 * m + 2) / 5) + 365 * y + INT(y / 4) - 32083;
    }
    return jd;
}

function newMoon(k) {
    var T = k / 1236.85;
    var T2 = T * T;
    var T3 = T2 * T;
    var dr = PI / 180;
    var Jd1 = 2415020.75933 + 29.53058868 * k + 0.0001178 * T2 - 0.000000155 * T3;
    Jd1 += 0.00033 * Math.sin((166.56 + 132.87 * T - 0.009173 * T2) * dr);
    var M = 359.2242 + 29.10535608 * k - 0.0000333 * T2 - 0.00000347 * T3;
    var Mpr = 306.0253 + 385.81691806 * k + 0.0107306 * T2 + 0.00001236 * T3;
    var F = 21.2964 + 390.67050646 * k - 0.0016528 * T2 - 0.00000239 * T3;
    var C1 = (0.1734 - 0.000393 * T) * Math.sin(M * dr) + 0.0021 * Math.sin(2 * M * dr);
    C1 -= 0.4068 * Math.sin(Mpr * dr) + 0.0161 * Math.sin(2 * Mpr * dr);
    C1 -= 0.0004 * Math.sin(3 * Mpr * dr);
    C1 += 0.0104 * Math.sin(2 * F * dr) - 0.0051 * Math.sin((M + Mpr) * dr);
    C1 -= 0.0074 * Math.sin((M - Mpr) * dr) + 0.0004 * Math.sin((2 * F + M) * dr);
    C1 -= 0.0004 * Math.sin((2 * F - M) * dr) - 0.0006 * Math.sin((2 * F + Mpr) * dr);
    C1 += 0.0010 * Math.sin((2 * F - Mpr) * dr) + 0.0005 * Math.sin((M + 2 * Mpr) * dr);
    return Jd1 + C1;
}

function sunLongitude(jdn) {
    var T = (jdn - 2451545.0) / 36525;
    var dr = PI / 180;
    var L0 = 280.46646 + 36000.76983 * T + 0.0003032 * T * T;
    var M = 357.52911 + 35999.05029 * T - 0.0001537 * T * T;
    var C = (1.914602 - 0.004817 * T - 0.000014 * T * T) * Math.sin(M * dr);
    C += (0.019993 - 0.000101 * T) * Math.sin(2 * M * dr) + 0.000289 * Math.sin(3 * M * dr);
    var theta = L0 + C;
    return INT((((theta % 360) + 360) % 360) / 30);
}

function getSunLongitude(dayNumber, timeZone) {
    return sunLongitude(dayNumber - 0.5 - timeZone / 24.0);
}

function getNewMoonDay(k, timeZone) {
    return INT(newMoon(k) + 0.5 + timeZone / 24.0);
}

function getLunarMonth11(yy, timeZone) {
    var k = INT((jdFromDate(31, 12, yy) - 2415021.0769986) / 29.530588853);
    var nm = getNewMoonDay(k, timeZone);
    while (getSunLongitude(nm, timeZone) >= 9) {
        k--;
        nm = getNewMoonDay(k, timeZone);
    }
    return nm;
}

function getLeapMonthOffset(a11, timeZone) {
    var k = INT((a11 - 2415021.0769986) / 29.530588853 + 0.5);
    var last = 0;
    var i = 1;
    var arc = getSunLongitude(getNewMoonDay(k + i, timeZone), timeZone);
    do {
        last = arc;
        i++;
        arc = getSunLongitude(getNewMoonDay(k + i, timeZone), timeZone);
    } while (arc !== last && i < 14);
    return i - 1;
}

function convertSolar2Lunar(dd, mm, yy, timeZone) {
    if (timeZone === undefined) timeZone = 7;
    var dayNumber = jdFromDate(dd, mm, yy);
    var k = INT((dayNumber - 2415021.0769986) / 29.530588853);
    var monthStart = getNewMoonDay(k + 1, timeZone);
    if (monthStart > dayNumber) {
        monthStart = getNewMoonDay(k, timeZone);
    } else {
        k++;
    }
    var a11 = getLunarMonth11(yy, timeZone);
    var b11 = a11;
    var lunarYear;
    if (a11 >= monthStart) {
        lunarYear = yy;
        a11 = getLunarMonth11(yy - 1, timeZone);
    } else {
        lunarYear = yy + 1;
        b11 = getLunarMonth11(yy + 1, timeZone);
    }
    var lunarDay = dayNumber - monthStart + 1;
    var diff = INT((monthStart - a11) / 29);
    var lunarLeap = 0;
    var lunarMonth = diff + 11;
    if (b11 - a11 > 365) {
        var leapOff = getLeapMonthOffset(a11, timeZone);
        var leapMonth = leapOff - 2;
        if (leapMonth < 0) leapMonth += 12;
        if (diff >= leapOff) {
            lunarMonth = diff + 10;
            if (diff === leapOff) lunarLeap = 1;
        }
    }
    if (lunarMonth > 12) lunarMonth -= 12;
    if (lunarMonth >= 11 && diff < 4) lunarYear--;
    return [lunarDay, lunarMonth, lunarYear, lunarLeap];
}

var CAN = ["Giáp", "Ất", "Bính", "Đinh", "Mậu", "Kỷ", "Canh", "Tân", "Nhâm", "Quý"];
var CHI = ["Tý", "Sửu", "Dần", "Mão", "Thìn", "Tỵ", "Ngọ", "Mùi", "Thân", "Dậu", "Tuất", "Hợi"];

// Trả về object chứa thông tin âm lịch đầy đủ
function getLunarDate(dd, mm, yy) {
    var res = convertSolar2Lunar(dd, mm, yy, 7);
    var jd = jdFromDate(dd, mm, yy);
    var lDay = res[0];
    var lMonth = res[1];
    var lYear = res[2];
    var isLeap = (res[3] === 1);

    var canDay = CAN[(jd + 9) % 10];
    var chiDay = CHI[(jd + 1) % 12];
    var canYear = CAN[(lYear + 6) % 10];
    var chiYear = CHI[(lYear + 8) % 12];
    var canMonth = CAN[(lYear * 12 + lMonth + 3) % 10];
    var chiMonth = CHI[(lMonth + 1) % 12];

    return {
        day: lDay,
        month: lMonth,
        year: lYear,
        isLeap: isLeap,
        canChiDay: canDay + " " + chiDay,
        canChiMonth: canMonth + " " + chiMonth,
        canChiYear: canYear + " " + chiYear
    };
}

// Chữ hiển thị trong ô lịch tháng (VD: "1/10", "15", "5")
function getLunarDayText(dd, mm, yy) {
    var res = convertSolar2Lunar(dd, mm, yy, 7);
    var lDay = res[0];
    var lMonth = res[1];
    var isLeap = (res[3] === 1);

    if (lDay === 1) {
        return "1/" + lMonth + (isLeap ? "N" : "");
    }
    return lDay.toString();
}

// Kiểm tra ngày đặc biệt (Mùng 1 hoặc Rằm)
function isSpecialDay(dd, mm, yy) {
    var res = convertSolar2Lunar(dd, mm, yy, 7);
    var lDay = res[0];
    return (lDay === 1 || lDay === 15);
}

function isFirstDayOfLunarMonth(dd, mm, yy) {
    var res = convertSolar2Lunar(dd, mm, yy, 7);
    return res[0] === 1;
}

// Chuỗi ngắn hiển thị trên thanh bar (VD: "05/10 ÂL")
function getBarLunarString(date) {
    if (!date) date = new Date();
    var res = convertSolar2Lunar(date.getDate(), date.getMonth() + 1, date.getFullYear(), 7);
    var dStr = (res[0] < 10 ? "0" : "") + res[0];
    var mStr = (res[1] < 10 ? "0" : "") + res[1];
    return dStr + "/" + mStr + (res[3] === 1 ? "N" : "") + " ÂL";
}

// Dòng tóm tắt hiển thị dưới lịch (VD: "Ngày 5 tháng 10 năm Bính Ngọ (Tân Mão)")
function getLunarFullSummary(date) {
    if (!date) date = new Date();
    var l = getLunarDate(date.getDate(), date.getMonth() + 1, date.getFullYear());
    return "Âm lịch: Ngày " + l.day + " tháng " + l.month + (l.isLeap ? " (Nhuận)" : "") + " năm " + l.canChiYear + " (" + l.canChiDay + ")";
}
