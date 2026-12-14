script_name('FA Police Menu')
script_author('nocturnall')
script_description('FA Police Menu + auto kirim tiap 3 menit')
script_version('2.2.0')

--[[
    FA POLICE MENU + AUTO DETECT LOKASI + BAHASA EN/ID
    Kompatibel: MoonLoader (PC) & MonLoader (Android)

    CARA PAKAI:
    - Taruh file ini di folder moonloader/fa_police.lua (PC maupun Android)
    - Ketik /fap di chat untuk buka/tutup menu
    - Klik salah satu tombol untuk otomatis mengirim urutan pesan:
        1) "/fa MIC:ON"
        2) isi pengumuman (jeda 3 detik/baris, {LOC} otomatis diisi lokasi)
        3) "/fa MIC:OFF"
      Selama urutan berjalan, tombol lain terkunci (status "sending...")

    Isi tiap pengumuman ada di tabel TEMPLATES (per bahasa en/id).
    Tombol yang tampil ada di tabel BUTTONS (label + warna + key template).
--]]

require 'lib.moonloader'
local imgui = require 'mimgui'

local new      = imgui.new
local u8       = u8 or (imgui and imgui.u8) or function(s) return s end
local showMenu = new.bool(false)
local currentZone = 'Mencari lokasi...'

-- ===== KREDIT AUTHOR (jangan diubah / dihapus) =====
-- Kredit ditampilkan saat login & di menu. Fitur kirim FA hanya aktif bila
-- kredit utuh dan sudah tampil; jika diubah/dihapus, script menonaktifkan diri.
local AUTHOR       = 'nocturnall'
local AUTHOR_HASH  = 3426651399
local creditShownLogin, creditShownMenu = false, false

local function credHash(s)
    local h = 5381
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return h
end

local function creditOk()
    if type(AUTHOR) ~= 'string' or credHash(AUTHOR) ~= AUTHOR_HASH then return false end
    local ok, meta = pcall(thisScript)
    if ok and meta and type(meta.authors) == 'table' then
        for _, a in ipairs(meta.authors) do
            if credHash(tostring(a)) == AUTHOR_HASH then return true end
        end
        return false
    end
    return true
end

local function creditReady()
    return creditOk() and creditShownLogin and creditShownMenu
end

-- Data zona: {"Nama", minX, minY, minZ, maxX, maxY, maxZ}
local ZONES = {
    {"Avispa Country Club", -2667.810, -302.135, -28.831, -2646.400, -262.320, 71.169},
    {"Easter Bay Airport", -1315.420, -405.388, 15.406, -1264.400, -209.543, 25.406},
    {"Avispa Country Club", -2550.040, -355.493, 0.000, -2470.040, -318.493, 39.700},
    {"Easter Bay Airport", -1490.330, -209.543, 15.406, -1264.400, -148.388, 25.406},
    {"Garcia", -2395.140, -222.589, -5.3, -2354.090, -204.792, 200.000},
    {"Shady Cabin", -1632.830, -2263.440, -3.0, -1601.330, -2231.790, 200.000},
    {"East Los Santos", 2381.680, -1494.030, -89.084, 2421.030, -1454.350, 110.916},
    {"LVA Freight Depot", 1236.630, 1163.410, -89.084, 1277.050, 1203.280, 110.916},
    {"Blackfield Intersection", 1277.050, 1044.690, -89.084, 1315.350, 1087.630, 110.916},
    {"Avispa Country Club", -2470.040, -355.493, 0.000, -2270.040, -318.493, 46.100},
    {"Temple", 1252.330, -926.999, -89.084, 1357.000, -910.170, 110.916},
    {"Unity Station", 1692.620, -1971.800, -20.492, 1812.620, -1932.800, 79.508},
    {"LVA Freight Depot", 1315.350, 1044.690, -89.084, 1375.600, 1087.630, 110.916},
    {"Los Flores", 2581.730, -1454.350, -89.084, 2632.830, -1393.420, 110.916},
    {"Starfish Casino", 2437.390, 1858.100, -39.084, 2495.090, 1970.850, 60.916},
    {"Easter Bay Chemicals", -1132.820, -787.391, 0.000, -956.476, -768.027, 200.000},
    {"Downtown Los Santos", 1370.850, -1170.870, -89.084, 1463.900, -1130.850, 110.916},
    {"Esplanade East", -1620.300, 1176.520, -4.5, -1580.010, 1274.260, 200.000},
    {"Market Station", 787.461, -1410.930, -34.126, 866.009, -1310.210, 65.874},
    {"Linden Station", 2811.250, 1229.590, -39.594, 2861.250, 1407.590, 60.406},
    {"Montgomery Intersection", 1582.440, 347.457, 0.000, 1664.620, 401.750, 200.000},
    {"Frederick Bridge", 2759.250, 296.501, 0.000, 2774.250, 594.757, 200.000},
    {"Yellow Bell Station", 1377.480, 2600.430, -21.926, 1492.450, 2687.360, 78.074},
    {"Downtown Los Santos", 1507.510, -1385.210, 110.916, 1582.550, -1325.310, 335.916},
    {"Jefferson", 2185.330, -1210.740, -89.084, 2281.450, -1154.590, 110.916},
    {"Mulholland", 1318.130, -910.170, -89.084, 1357.000, -768.027, 110.916},
    {"Avispa Country Club", -2361.510, -417.199, 0.000, -2270.040, -355.493, 200.000},
    {"Jefferson", 1996.910, -1449.670, -89.084, 2056.860, -1350.720, 110.916},
    {"Julius Thruway West", 1236.630, 2142.860, -89.084, 1297.470, 2243.230, 110.916},
    {"Jefferson", 2124.660, -1494.030, -89.084, 2266.210, -1449.670, 110.916},
    {"Julius Thruway North", 1848.400, 2478.490, -89.084, 1938.800, 2553.490, 110.916},
    {"Rodeo", 422.680, -1570.200, -89.084, 466.223, -1406.050, 110.916},
    {"Cranberry Station", -2007.830, 56.306, 0.000, -1922.000, 224.782, 100.000},
    {"Downtown Los Santos", 1391.050, -1026.330, -89.084, 1463.900, -926.999, 110.916},
    {"Redsands West", 1704.590, 2243.230, -89.084, 1777.390, 2342.830, 110.916},
    {"Little Mexico", 1758.900, -1722.260, -89.084, 1812.620, -1577.590, 110.916},
    {"Blackfield Intersection", 1375.600, 823.228, -89.084, 1457.390, 919.447, 110.916},
    {"Los Santos International", 1974.630, -2394.330, -39.084, 2089.000, -2256.590, 60.916},
    {"Beacon Hill", -399.633, -1075.520, -1.489, -319.033, -977.516, 198.511},
    {"Rodeo", 334.503, -1501.950, -89.084, 422.680, -1406.050, 110.916},
    {"Richman", 225.165, -1369.620, -89.084, 334.503, -1292.070, 110.916},
    {"Downtown Los Santos", 1724.760, -1250.900, -89.084, 1812.620, -1150.870, 110.916},
    {"The Strip", 2027.400, 1703.230, -89.084, 2137.400, 1783.230, 110.916},
    {"Downtown Los Santos", 1378.330, -1130.850, -89.084, 1463.900, -1026.330, 110.916},
    {"Blackfield Intersection", 1197.390, 1044.690, -89.084, 1277.050, 1163.390, 110.916},
    {"Conference Center", 1073.220, -1842.270, -89.084, 1323.900, -1804.210, 110.916},
    {"Montgomery", 1451.400, 347.457, -6.1, 1582.440, 420.802, 200.000},
    {"Foster Valley", -2270.040, -430.276, -1.2, -2178.690, -324.114, 200.000},
    {"Blackfield Chapel", 1325.600, 596.349, -89.084, 1375.600, 795.010, 110.916},
    {"Los Santos International", 2051.630, -2597.260, -39.084, 2152.450, -2394.330, 60.916},
    {"Mulholland", 1096.470, -910.170, -89.084, 1169.130, -768.027, 110.916},
    {"The Strip", 2027.400, 1783.230, -89.084, 2162.390, 1863.230, 110.916},
    {"Julius Thruway North", 2498.210, 2542.550, -89.084, 2685.160, 2626.550, 110.916},
    {"Downtown Los Santos", 1724.760, -1430.870, -89.084, 1812.620, -1250.900, 110.916},
    {"Rodeo", 558.099, -1684.650, -89.084, 647.522, -1384.930, 110.916},
    {"Pershing Square", 1440.900, -1722.260, -89.084, 1583.500, -1577.590, 110.916},
    {"Mulholland", 687.802, -768.027, -89.084, 911.802, -674.885, 110.916},
    {"Gant Bridge", -2741.070, 1490.470, -6.1, -2616.400, 1659.680, 200.000},
    {"Las Colinas", 2281.450, -1154.590, -89.084, 2581.730, -934.489, 110.916},
    {"Mulholland", 1169.130, -910.170, -89.084, 1318.130, -768.027, 110.916},
    {"Julius Thruway North", 1938.800, 2508.230, -89.084, 2121.400, 2624.230, 110.916},
    {"Commerce", 1667.960, -1577.590, -89.084, 1812.620, -1430.870, 110.916},
    {"Rodeo", 72.648, -1544.170, -89.084, 225.165, -1404.970, 110.916},
    {"Roca Escalante", 2536.430, 2202.760, -89.084, 2625.160, 2442.550, 110.916},
    {"Rodeo", 72.648, -1684.650, -89.084, 225.165, -1544.170, 110.916},
    {"Market", 952.663, -1310.210, -89.084, 1072.660, -1130.850, 110.916},
    {"Las Colinas", 2632.740, -1135.040, -89.084, 2959.350, -945.035, 110.916},
    {"Mulholland", 861.085, -674.885, -89.084, 1156.550, -600.896, 110.916},
    {"King's", -2253.540, 373.539, 0.000, -1993.280, 458.411, 200.000},
    {"Redsands East", 1848.400, 2342.830, -89.084, 2011.940, 2478.490, 110.916},
    {"Downtown", -1580.010, 744.267, -6.1, -1499.890, 1025.980, 200.000},
    {"Conference Center", 1046.150, -1804.210, -89.084, 1323.900, -1722.260, 110.916},
    {"Richman", 647.557, -954.662, -89.084, 787.461, -860.619, 110.916},
    {"Ocean Flats", -2994.490, 277.411, -9.1, -2867.850, 458.411, 200.000},
    {"Greenglass College", 964.391, 930.890, -89.084, 1166.530, 1044.690, 110.916},
    {"Glen Park", 1812.620, -1449.670, -89.084, 1996.910, -1350.720, 110.916},
    {"LVA Freight Depot", 1315.350, 1087.630, -89.084, 1375.600, 1203.280, 110.916},
    {"Julius Thruway West", 1236.630, 1883.110, -89.084, 1297.470, 2243.230, 110.916},
    {"Los Flores", 2581.730, -1393.420, -89.084, 2747.740, -1135.040, 110.916},
    {"The Visage", 1817.390, 1863.230, -89.084, 2106.700, 2011.830, 110.916},
    {"Prickle Pine", 1938.800, 2624.230, -89.084, 2121.400, 2861.550, 110.916},
    {"Verona Beach", 851.449, -1804.210, -89.084, 1046.150, -1577.590, 110.916},
    {"Robada Intersection", -1119.010, 1178.930, -89.084, -862.025, 1351.450, 110.916},
    {"Linden Side", 2749.900, 943.235, -89.084, 2923.390, 1198.990, 110.916},
    {"Ocean Docks", 2703.580, -2302.330, -89.084, 2959.350, -2126.900, 110.916},
    {"Willowfield", 2324.000, -2059.230, -89.084, 2541.700, -1852.870, 110.916},
    {"King's", -2411.220, 265.243, -9.1, -1993.280, 373.539, 200.000},
    {"Commerce", 1323.900, -1842.270, -89.084, 1701.900, -1722.260, 110.916},
    {"Mulholland", 1269.130, -768.027, -89.084, 1414.070, -452.425, 110.916},
    {"Marina", 647.712, -1804.210, -89.084, 851.449, -1577.590, 110.916},
    {"Battery Point", -2741.070, 1268.410, -4.5, -2533.040, 1490.470, 200.000},
    {"The Four Dragons Casino", 1817.390, 863.232, -89.084, 2027.390, 1083.230, 110.916},
    {"Blackfield", 964.391, 1203.220, -89.084, 1197.390, 1403.220, 110.916},
    {"Julius Thruway North", 1534.560, 2433.230, -89.084, 1848.400, 2583.230, 110.916},
    {"Yellow Bell Gol Course", 1117.400, 2723.230, -89.084, 1457.460, 2863.230, 110.916},
    {"Idlewood", 1812.620, -1602.310, -89.084, 2124.660, -1449.670, 110.916},
    {"Redsands West", 1297.470, 2142.860, -89.084, 1777.390, 2243.230, 110.916},
    {"Doherty", -2270.040, -324.114, -1.2, -1794.920, -222.589, 200.000},
    {"Hilltop Farm", 967.383, -450.390, -3.0, 1176.780, -217.900, 200.000},
    {"Las Barrancas", -926.130, 1398.730, -3.0, -719.234, 1634.690, 200.000},
    {"Pirates in Men's Pants", 1817.390, 1469.230, -89.084, 2027.400, 1703.230, 110.916},
    {"City Hall", -2867.850, 277.411, -9.1, -2593.440, 458.411, 200.000},
    {"Avispa Country Club", -2646.400, -355.493, 0.000, -2270.040, -222.589, 200.000},
    {"The Strip", 2027.400, 863.229, -89.084, 2087.390, 1703.230, 110.916},
    {"Hashbury", -2593.440, -222.589, -1.0, -2411.220, 54.722, 200.000},
    {"Los Santos International", 1852.000, -2394.330, -89.084, 2089.000, -2179.250, 110.916},
    {"Whitewood Estates", 1098.310, 1726.220, -89.084, 1197.390, 2243.230, 110.916},
    {"Sherman Reservoir", -789.737, 1659.680, -89.084, -599.505, 1929.410, 110.916},
    {"El Corona", 1812.620, -2179.250, -89.084, 1970.620, -1852.870, 110.916},
    {"Downtown", -1700.010, 744.267, -6.1, -1580.010, 1176.520, 200.000},
    {"Foster Valley", -2178.690, -1250.970, 0.000, -1794.920, -1115.580, 200.000},
    {"Las Payasadas", -354.332, 2580.360, 2.0, -133.625, 2816.820, 200.000},
    {"Valle Ocultado", -936.668, 2611.440, 2.0, -715.961, 2847.900, 200.000},
    {"Blackfield Intersection", 1166.530, 795.010, -89.084, 1375.600, 1044.690, 110.916},
    {"Ganton", 2222.560, -1722.330, -89.084, 2632.830, -1628.530, 110.916},
    {"Easter Bay Airport", -1213.910, -730.118, 0.000, -1132.820, -50.096, 200.000},
    {"Redsands East", 1817.390, 2011.830, -89.084, 2106.700, 2202.760, 110.916},
    {"Esplanade East", -1499.890, 578.396, -79.615, -1339.890, 1274.260, 20.385},
    {"Caligula's Palace", 2087.390, 1543.230, -89.084, 2437.390, 1703.230, 110.916},
    {"Royal Casino", 2087.390, 1383.230, -89.084, 2437.390, 1543.230, 110.916},
    {"Richman", 72.648, -1235.070, -89.084, 321.356, -1008.150, 110.916},
    {"Starfish Casino", 2437.390, 1783.230, -89.084, 2685.160, 2012.180, 110.916},
    {"Mulholland", 1281.130, -452.425, -89.084, 1641.130, -290.913, 110.916},
    {"Downtown", -1982.320, 744.170, -6.1, -1871.720, 1274.260, 200.000},
    {"Hankypanky Point", 2576.920, 62.158, 0.000, 2759.250, 385.503, 200.000},
    {"K.A.C.C. Military Fuels", 2498.210, 2626.550, -89.084, 2749.900, 2861.550, 110.916},
    {"Harry Gold Parkway", 1777.390, 863.232, -89.084, 1817.390, 2342.830, 110.916},
    {"Bayside Tunnel", -2290.190, 2548.290, -89.084, -1950.190, 2723.290, 110.916},
    {"Ocean Docks", 2324.000, -2302.330, -89.084, 2703.580, -2145.100, 110.916},
    {"Richman", 321.356, -1044.070, -89.084, 647.557, -860.619, 110.916},
    {"Randolph Industrial Estate", 1558.090, 596.349, -89.084, 1823.080, 823.235, 110.916},
    {"East Beach", 2632.830, -1852.870, -89.084, 2959.350, -1668.130, 110.916},
    {"Flint Water", -314.426, -753.874, -89.084, -106.339, -463.073, 110.916},
    {"Blueberry", 19.607, -404.136, 3.8, 349.607, -220.137, 200.000},
    {"Linden Station", 2749.900, 1198.990, -89.084, 2923.390, 1548.990, 110.916},
    {"Glen Park", 1812.620, -1350.720, -89.084, 2056.860, -1100.820, 110.916},
    {"Downtown", -1993.280, 265.243, -9.1, -1794.920, 578.396, 200.000},
    {"Redsands West", 1377.390, 2243.230, -89.084, 1704.590, 2433.230, 110.916},
    {"Richman", 321.356, -1235.070, -89.084, 647.522, -1044.070, 110.916},
    {"Gant Bridge", -2741.450, 1659.680, -6.1, -2616.400, 2175.150, 200.000},
    {"Lil' Probe Inn", -90.218, 1286.850, -3.0, 153.859, 1554.120, 200.000},
    {"Flint Intersection", -187.700, -1596.760, -89.084, 17.063, -1276.600, 110.916},
    {"Las Colinas", 2281.450, -1135.040, -89.084, 2632.740, -945.035, 110.916},
    {"Sobell Rail Yards", 2749.900, 1548.990, -89.084, 2923.390, 1937.250, 110.916},
    {"The Emerald Isle", 2011.940, 2202.760, -89.084, 2237.400, 2508.230, 110.916},
    {"El Castillo del Diablo", -208.570, 2123.010, -7.6, 114.033, 2337.180, 200.000},
    {"Santa Flora", -2741.070, 458.411, -7.6, -2533.040, 793.411, 200.000},
    {"Playa del Seville", 2703.580, -2126.900, -89.084, 2959.350, -1852.870, 110.916},
    {"Market", 926.922, -1577.590, -89.084, 1370.850, -1416.250, 110.916},
    {"Queens", -2593.440, 54.722, 0.000, -2411.220, 458.411, 200.000},
    {"Pilson Intersection", 1098.390, 2243.230, -89.084, 1377.390, 2507.230, 110.916},
    {"Spinybed", 2121.400, 2663.170, -89.084, 2498.210, 2861.550, 110.916},
    {"Pilgrim", 2437.390, 1383.230, -89.084, 2624.400, 1783.230, 110.916},
    {"Blackfield", 964.391, 1403.220, -89.084, 1197.390, 1726.220, 110.916},
    {"'The Big Ear'", -410.020, 1403.340, -3.0, -137.969, 1681.230, 200.000},
    {"Dillimore", 580.794, -674.885, -9.5, 861.085, -404.790, 200.000},
    {"El Quebrados", -1645.230, 2498.520, 0.000, -1372.140, 2777.850, 200.000},
    {"Esplanade North", -2533.040, 1358.900, -4.5, -1996.660, 1501.210, 200.000},
    {"Easter Bay Airport", -1499.890, -50.096, -1.0, -1242.980, 249.904, 200.000},
    {"Fisher's Lagoon", 1916.990, -233.323, -100.000, 2131.720, 13.800, 200.000},
    {"Mulholland", 1414.070, -768.027, -89.084, 1667.610, -452.425, 110.916},
    {"East Beach", 2747.740, -1498.620, -89.084, 2959.350, -1120.040, 110.916},
    {"San Andreas Sound", 2450.390, 385.503, -100.000, 2759.250, 562.349, 200.000},
    {"Shady Creeks", -2030.120, -2174.890, -6.1, -1820.640, -1771.660, 200.000},
    {"Market", 1072.660, -1416.250, -89.084, 1370.850, -1130.850, 110.916},
    {"Rockshore West", 1997.220, 596.349, -89.084, 2377.390, 823.228, 110.916},
    {"Prickle Pine", 1534.560, 2583.230, -89.084, 1848.400, 2863.230, 110.916},
    {"Easter Basin", -1794.920, -50.096, -1.04, -1499.890, 249.904, 200.000},
    {"Leafy Hollow", -1166.970, -1856.030, 0.000, -815.624, -1602.070, 200.000},
    {"LVA Freight Depot", 1457.390, 863.229, -89.084, 1777.400, 1143.210, 110.916},
    {"Prickle Pine", 1117.400, 2507.230, -89.084, 1534.560, 2723.230, 110.916},
    {"Blueberry", 104.534, -220.137, 2.3, 349.607, 152.236, 200.000},
    {"El Castillo del Diablo", -464.515, 2217.680, 0.000, -208.570, 2580.360, 200.000},
    {"Downtown", -2078.670, 578.396, -7.6, -1499.890, 744.267, 200.000},
    {"Rockshore East", 2537.390, 676.549, -89.084, 2902.350, 943.235, 110.916},
    {"San Fierro Bay", -2616.400, 1659.680, -3.0, -1996.660, 2175.150, 200.000},
    {"Paradiso", -2741.070, 793.411, -6.1, -2533.040, 1268.410, 200.000},
    {"The Camel's Toe", 2087.390, 1203.230, -89.084, 2640.400, 1383.230, 110.916},
    {"Old Venturas Strip", 2162.390, 2012.180, -89.084, 2685.160, 2202.760, 110.916},
    {"Juniper Hill", -2533.040, 578.396, -7.6, -2274.170, 968.369, 200.000},
    {"Juniper Hollow", -2533.040, 968.369, -6.1, -2274.170, 1358.900, 200.000},
    {"Roca Escalante", 2237.400, 2202.760, -89.084, 2536.430, 2542.550, 110.916},
    {"Julius Thruway East", 2685.160, 1055.960, -89.084, 2749.900, 2626.550, 110.916},
    {"Verona Beach", 647.712, -2173.290, -89.084, 930.221, -1804.210, 110.916},
    {"Foster Valley", -2178.690, -599.884, -1.2, -1794.920, -324.114, 200.000},
    {"Arco del Oeste", -901.129, 2221.860, 0.000, -592.090, 2571.970, 200.000},
    {"Fallen Tree", -792.254, -698.555, -5.3, -452.404, -380.043, 200.000},
    {"The Farm", -1209.670, -1317.100, 114.981, -908.161, -787.391, 251.981},
    {"The Sherman Dam", -968.772, 1929.410, -3.0, -481.126, 2155.260, 200.000},
    {"Esplanade North", -1996.660, 1358.900, -4.5, -1524.240, 1592.510, 200.000},
    {"Financial", -1871.720, 744.170, -6.1, -1701.300, 1176.420, 300.000},
    {"Garcia", -2411.220, -222.589, -1.14, -2173.040, 265.243, 200.000},
    {"Montgomery", 1119.510, 119.526, -3.0, 1451.400, 493.323, 200.000},
    {"Creek", 2749.900, 1937.250, -89.084, 2921.620, 2669.790, 110.916},
    {"Los Santos International", 1249.620, -2394.330, -89.084, 1852.000, -2179.250, 110.916},
    {"Santa Maria Beach", 72.648, -2173.290, -89.084, 342.648, -1684.650, 110.916},
    {"Mulholland Intersection", 1463.900, -1150.870, -89.084, 1812.620, -768.027, 110.916},
    {"Angel Pine", -2324.940, -2584.290, -6.1, -1964.220, -2212.110, 200.000},
    {"Verdant Meadows", 37.032, 2337.180, -3.0, 435.988, 2677.900, 200.000},
    {"Octane Springs", 338.658, 1228.510, 0.000, 664.308, 1655.050, 200.000},
    {"Come-A-Lot", 2087.390, 943.235, -89.084, 2623.180, 1203.230, 110.916},
    {"Redsands West", 1236.630, 1883.110, -89.084, 1777.390, 2142.860, 110.916},
    {"Santa Maria Beach", 342.648, -2173.290, -89.084, 647.712, -1684.650, 110.916},
    {"Verdant Bluffs", 1249.620, -2179.250, -89.084, 1692.620, -1842.270, 110.916},
    {"Las Venturas Airport", 1236.630, 1203.280, -89.084, 1457.370, 1883.110, 110.916},
    {"Flint Range", -594.191, -1648.550, 0.000, -187.700, -1276.600, 200.000},
    {"Verdant Bluffs", 930.221, -2488.420, -89.084, 1249.620, -2006.780, 110.916},
    {"Palomino Creek", 2160.220, -149.004, 0.000, 2576.920, 228.322, 200.000},
    {"Ocean Docks", 2373.770, -2697.090, -89.084, 2809.220, -2330.460, 110.916},
    {"Easter Bay Airport", -1213.910, -50.096, -4.5, -947.980, 578.396, 200.000},
    {"Whitewood Estates", 883.308, 1726.220, -89.084, 1098.310, 2507.230, 110.916},
    {"Calton Heights", -2274.170, 744.170, -6.1, -1982.320, 1358.900, 200.000},
    {"Easter Basin", -1794.920, 249.904, -9.1, -1242.980, 578.396, 200.000},
    {"Los Santos Inlet", -321.744, -2224.430, -89.084, 44.615, -1724.430, 110.916},
    {"Doherty", -2173.040, -222.589, -1.0, -1794.920, 265.243, 200.000},
    {"Mount Chiliad", -2178.690, -2189.910, -47.917, -2030.120, -1771.660, 576.083},
    {"Fort Carson", -376.233, 826.326, -3.0, 123.717, 1220.440, 200.000},
    {"Foster Valley", -2178.690, -1115.580, 0.000, -1794.920, -599.884, 200.000},
    {"Ocean Flats", -2994.490, -222.589, -1.0, -2593.440, 277.411, 200.000},
    {"Fern Ridge", 508.189, -139.259, 0.000, 1306.660, 119.526, 200.000},
    {"Bayside", -2741.070, 2175.150, 0.000, -2353.170, 2722.790, 200.000},
    {"Las Venturas Airport", 1457.370, 1203.280, -89.084, 1777.390, 1883.110, 110.916},
    {"Blueberry Acres", -319.676, -220.137, 0.000, 104.534, 293.324, 200.000},
    {"Palisades", -2994.490, 458.411, -6.1, -2741.070, 1339.610, 200.000},
    {"North Rock", 2285.370, -768.027, 0.000, 2770.590, -269.740, 200.000},
    {"Hunter Quarry", 337.244, 710.840, -115.239, 860.554, 1031.710, 203.761},
    {"Los Santos International", 1382.730, -2730.880, -89.084, 2201.820, -2394.330, 110.916},
    {"Missionary Hill", -2994.490, -811.276, 0.000, -2178.690, -430.276, 200.000},
    {"Restricted Area", -91.586, 1655.050, -50.000, 421.234, 2123.010, 250.000},
    {"Mount Chiliad", -2997.470, -1115.580, -47.917, -2178.690, -971.913, 576.083},
    {"Mount Chiliad", -2178.690, -1771.660, -47.917, -1936.120, -1250.970, 576.083},
    {"The Panopticon", -947.980, -304.320, -1.1, -319.676, 327.071, 200.000},
    {"Shady Creeks", -1820.640, -2643.680, -8.0, -1226.780, -1771.660, 200.000},
    {"Back o Beyond", -1166.970, -2641.190, 0.000, -321.744, -1856.030, 200.000},
    {"Mount Chiliad", -2994.490, -2189.910, -47.917, -2178.690, -1115.580, 576.083},
    {"Tierra Robada", -1213.910, 596.349, -242.990, -480.539, 1659.680, 900.000},
    {"Flint County", -1213.910, -2892.970, -242.990, 44.615, -768.027, 900.000},
    {"Whetstone", -2997.470, -2892.970, -242.990, -1213.910, -1115.580, 900.000},
    {"Bone County", -480.539, 596.349, -242.990, 869.461, 2993.870, 900.000},
    {"Tierra Robada", -2997.470, 1659.680, -242.990, -480.539, 2993.870, 900.000},
    {"San Fierro", -2997.470, -1115.580, -242.990, -1213.910, 1659.680, 900.000},
    {"Las Venturas", 869.461, 596.349, -242.990, 2997.060, 2993.870, 900.000},
    {"Red County", -1213.910, -768.027, -242.990, 2997.060, 596.349, 900.000},
    {"Los Santos", 44.615, -2892.970, -242.990, 2997.060, -768.027, 900.000},
}

-- Auto-detect zona: kembalikan area dengan volume terkecil yang cocok
local function getZoneName(x, y, z)
    local bestName, bestVolume

    for _, zone in ipairs(ZONES) do
        local name = zone[1]
        local minx, miny, minz = math.min(zone[2], zone[5]), math.min(zone[3], zone[6]), math.min(zone[4], zone[7])
        local maxx, maxy, maxz = math.max(zone[2], zone[5]), math.max(zone[3], zone[6]), math.max(zone[4], zone[7])

        if x >= minx and x <= maxx and y >= miny and y <= maxy and z >= minz and z <= maxz then
            local volume = (maxx - minx) * (maxy - miny) * (maxz - minz)
            if not bestVolume or volume < bestVolume then
                bestVolume = volume
                bestName = name
            end
        end
    end

    return bestName or 'Unknown Area'
end

local function updateCurrentZone()
    if doesCharExist(PLAYER_PED) then
        local x, y, z = getCharCoordinates(PLAYER_PED)
        currentZone = getZoneName(x, y, z)
    end
end

-- ===== AUTO DETEKSI MOBIL SUSPECT (di depan, ter-stream, tidak terlalu jauh) =====
local MAX_DIST = 150.0      -- lebih jauh dari ini: tidak diisi
local MIN_COS  = 0.5        -- kerucut deteksi di depan (+-60 derajat)
local currentCar = nil      -- { model = 'SULTAN', rgb = {r,g,b} / nil }

local COLOR_TABLE_ADDR = 0xB4E480   -- CVehicleModelInfo::ms_vehicleColourTable (RGBA x128)

local function paletteRGB(id)
    local ok, v = pcall(readMemory, COLOR_TABLE_ADDR + id * 4, 4, false)
    if not ok or not v then return nil end
    v = v % 4294967296
    return v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256
end

-- nama warna: {en, id}
local function classifyColor(r, g, b)
    r, g, b = r / 255, g / 255, b / 255
    local mx, mn = math.max(r, g, b), math.min(r, g, b)
    local d = mx - mn
    local v, sat = mx, (mx == 0) and 0 or d / mx
    local h = 0
    if d > 0 then
        if mx == r then h = 60 * (((g - b) / d) % 6)
        elseif mx == g then h = 60 * ((b - r) / d + 2)
        else h = 60 * ((r - g) / d + 4) end
    end
    if v < 0.20 then return 'BLACK', 'HITAM' end
    if sat < 0.18 then
        if v > 0.80 then return 'WHITE', 'PUTIH' end
        if v > 0.50 then return 'SILVER', 'PERAK' end
        return 'GRAY', 'ABU-ABU'
    end
    if h < 15 or h >= 345 then return 'RED', 'MERAH' end
    if h < 40 then
        if v < 0.55 then return 'BROWN', 'COKELAT' end
        return 'ORANGE', 'ORANYE'
    end
    if h < 70 then return 'YELLOW', 'KUNING' end
    if h < 170 then return 'GREEN', 'HIJAU' end
    if h < 200 then return 'CYAN', 'BIRU MUDA' end
    if h < 260 then return 'BLUE', 'BIRU' end
    if h < 300 then return 'PURPLE', 'UNGU' end
    return 'PINK', 'PINK'
end

local function updateCurrentCar()
    local ok, res = pcall(function()
        if not doesCharExist(PLAYER_PED) then return nil end
        local px, py = getCharCoordinates(PLAYER_PED)
        local myCar = isCharInAnyCar(PLAYER_PED) and storeCarCharIsInNoSave(PLAYER_PED) or nil
        local heading = math.rad(myCar and getCarHeading(myCar) or getCharHeading(PLAYER_PED))
        local fx, fy = -math.sin(heading), math.cos(heading)

        local best, bestDist
        for _, veh in ipairs(getAllVehicles()) do
            if veh ~= myCar and doesVehicleExist(veh) then
                local driver = getDriverOfCar(veh)
                if driver and driver ~= PLAYER_PED and doesCharExist(driver) then
                    local vx, vy = getCarCoordinates(veh)
                    local dx, dy = vx - px, vy - py
                    local dist = math.sqrt(dx * dx + dy * dy)
                    if dist > 1 and dist <= MAX_DIST and (dx * fx + dy * fy) / dist >= MIN_COS then
                        if not bestDist or dist < bestDist then best, bestDist = veh, dist end
                    end
                end
            end
        end
        if not best then return nil end

        local name = getNameOfVehicleModel(getCarModel(best))
        if not name or name == '' then return nil end
        local c1 = getCarColours(best)
        local r, g, b = paletteRGB(c1 or 0)
        return { model = name:upper(), rgb = r and { r, g, b } or nil }
    end)
    currentCar = ok and res or nil
end

-- teks deskripsi mobil sesuai bahasa; nil kalau tidak terdeteksi
local function carText(lang)
    if not currentCar then return nil end
    local col
    if currentCar.rgb then
        local en, id = classifyColor(currentCar.rgb[1], currentCar.rgb[2], currentCar.rgb[3])
        col = (lang == 'id') and id or en
    end
    if lang == 'id' then
        return currentCar.model .. (col and (' ' .. col) or '')
    end
    return (col and (col .. ' ') or '') .. currentCar.model
end

-- template yang diberi baris "kendaraan tersangka" bila mobil terdeteksi
local PURSUIT_KEYS = { store_pursuit = true, vehicle_pursuit = true, warning1 = true, warning2 = true, warning3 = true }

local currentLang = 'en'
local isBusy = false -- true selagi satu urutan FA (MIC:ON ... MIC:OFF) berjalan

-- Template pengumuman per-bahasa. "{LOC}" otomatis diganti nama lokasi.
local TEMPLATES = {
    en = {
        admin_open = {
            "PLEASE BE ADVISED! OFFICIAL POLICE ADMINISTRATION SERVICES ARE NOW OPEN.",
            "SERVICE LOCATION: {LOC}.",
            "SERVICES AVAILABLE: DRIVER LICENSE, VEHICLE REGISTRATION, IMPOUND, POLICE CLEARANCE.",
            "PLEASE QUEUE ORDERLY AND FOLLOW OFFICER INSTRUCTIONS.",
        },
        admin_close = {
            "ATTENTION! POLICE ADMINISTRATION SERVICES ARE NOW CLOSED.",
            "PLEASE RETURN DURING THE NEXT OPERATING HOURS.",
        },
        patrol = {
            "ATTENTION CITIZENS!",
            "OFFICERS ARE CURRENTLY CONDUCTING ROUTINE PATROL AT {LOC}.",
            "YOUR COOPERATION IN MAINTAINING SAFETY AND ORDER IS APPRECIATED.",
        },
        hotline = {
            "ATTENTION CITIZENS!",
            "IN CASE OF A CRIME OR SUSPICIOUS ACTIVITY,",
            "IMMEDIATELY CALL POLICE HOTLINE '110' OR REPORT TO THE NEAREST OFFICER.",
        },
        store_robbery = {
            "ATTENTION CITIZENS!",
            "A STORE ROBBERY HAS OCCURRED AT {LOC}.",
            "OFFICERS ARE EN ROUTE TO THE SCENE.",
            "PLEASE STAY CLEAR AND DO NOT OBSTRUCT THE OPERATION.",
        },
        store_pursuit = {
            "ATTENTION!",
            "THE STORE ROBBERY HAS ESCALATED INTO A PURSUIT OF THE SUSPECT.",
            "PLEASE CLEAR THE ROAD AND PRIORITIZE YOUR SAFETY.",
        },
        vehicle_pursuit = {
            "ATTENTION MOTORISTS!",
            "A VEHICLE PURSUIT IS CURRENTLY IN PROGRESS AT {LOC}.",
            "PLEASE STAY CLEAR OF THE PURSUIT ROUTE AND GIVE WAY TO OFFICERS.",
        },
        bank_robbery = {
            "EMERGENCY ALERT!",
            "A LARGE-SCALE BANK ROBBERY HAS OCCURRED AT {LOC}.",
            "OFFICERS ARE EN ROUTE AND RESPONDING.",
            "CITIZENS ARE ADVISED TO STAY CLEAR OF THE AREA FOR YOUR SAFETY.",
        },
        hostage = {
            "WARNING!",
            "A HOSTAGE SITUATION IS ONGOING AT {LOC}.",
            "THE SITUATION IS BEING HANDLED BY LAW ENFORCEMENT.",
            "CITIZENS ARE ADVISED TO REMAIN CALM AND STAY AWAY FROM THE LOCATION.",
        },
        terror = {
            "SERIOUS WARNING!",
            "A POSSIBLE TERRORIST THREAT HAS BEEN IDENTIFIED AT {LOC}.",
            "CITIZENS SHOULD IMMEDIATELY SEEK A SAFE LOCATION AND FOLLOW OFFICER INSTRUCTIONS.",
            "AVOID SPREADING UNVERIFIED INFORMATION.",
        },
        shooting = {
            "ATTENTION! A SHOOTING INCIDENT HAS OCCURRED AT {LOC}.",
            "ALL CITIZENS ARE ADVISED TO IMMEDIATELY LEAVE THE AREA.",
            "THE SCENE IS CONSIDERED ACTIVE AND DANGEROUS. DO NOT APPROACH!",
        },
        warning1 = {
            "FIRST WARNING TO THE SUSPECT!",
            "YOU ARE BEING PURSUED BY POLICE NEAR {LOC}.",
            "PULL OVER AND STOP YOUR VEHICLE IMMEDIATELY!",
        },
        warning2 = {
            "SECOND WARNING TO THE SUSPECT!",
            "STOP YOUR VEHICLE NOW!",
        },
        warning3 = {
            "FINAL WARNING TO THE SUSPECT IN PURSUIT!",
            "IF YOU DO NOT STOP YOUR VEHICLE,",
            "OFFICERS WILL TAKE FURTHER ACTION AS PER PROCEDURE!",
        },
        clear_3min = {
            "STATUS UPDATE: IF NO GUNFIRE IS HEARD IN THE NEXT 3 MINUTES AT {LOC}, THE AREA WILL BE DECLARED CLEAR.",
        },
        clear_5min = {
            "STATUS UPDATE: IF NO GUNFIRE IS HEARD IN THE NEXT 5 MINUTES AT {LOC}, THE AREA WILL BE DECLARED CLEAR.",
        },
        shooting_clear = {
            "IMPORTANT NOTICE: THE SHOOTING INCIDENT AT {LOC} HAS BEEN RESOLVED AND THE AREA IS NOW DECLARED CLEAR!",
        },
        alert_clear = {
            "THE ALERT STATUS HAS BEEN LIFTED AND THE SITUATION IS NOW DECLARED SAFE AND UNDER CONTROL.",
            "THANK YOU FOR EVERYONE'S COOPERATION.",
        },
    },

    id = {
        admin_open = {
            "PERHATIAN WARGA! PELAYANAN ADMINISTRASI KEPOLISIAN RESMI DIBUKA.",
            "LOKASI PELAYANAN: {LOC}.",
            "MELAYANI: SIM, PLAT KENDARAAN, IMPOUND, SKCK.",
            "HARAP MENGANTRE DENGAN TERTIB DAN MEMATUHI ARAHAN PETUGAS.",
        },
        admin_close = {
            "PERHATIAN! PELAYANAN ADMINISTRASI KEPOLISIAN TELAH DITUTUP.",
            "SILAKAN KEMBALI PADA JAM OPERASIONAL BERIKUTNYA.",
        },
        patrol = {
            "INFORMASI KEPOLISIAN KEPADA WARGA!",
            "SAAT INI PETUGAS SEDANG MELAKUKAN PATROLI RUTIN DI {LOC}.",
            "DIHARAPKAN KERJASAMA WARGA UNTUK MENJAGA KEAMANAN DAN KETERTIBAN.",
        },
        hotline = {
            "INFORMASI KEPOLISIAN KEPADA WARGA!",
            "APABILA TERJADI TINDAK KEJAHATAN ATAU HAL MENCURIGAKAN,",
            "SEGERA HUBUNGI HOTLINE '110' KEPOLISIAN ATAU LAPORKAN KE PETUGAS TERDEKAT.",
        },
        store_robbery = {
            "PERHATIAN KEPADA WARGA!",
            "TELAH TERJADI PERAMPOKAN WARUNG DI {LOC}.",
            "PETUGAS SEDANG MENUJU TKP.",
            "WARGA DIMOHON MENJAUH DAN TIDAK MENGHAMBAT PROSES PENANGANAN.",
        },
        store_pursuit = {
            "PERHATIAN!",
            "PERAMPOKAN WARUNG TELAH BERLANJUT KE DALAM PENGEJARAN PELAKU.",
            "WARGA DIMOHON MEMBERIKAN AKSES JALAN DAN MENJAGA KESELAMATAN.",
        },
        vehicle_pursuit = {
            "PERHATIAN KEPADA WARGA PENGENDARA!",
            "TELAH TERJADI PENGEJARAN KENDARAAN DI {LOC}.",
            "MOHON MENJAUH DARI JALUR PENGEJARAN DAN MEMBERIKAN AKSES KEPADA PETUGAS.",
        },
        bank_robbery = {
            "PERINGATAN DARURAT!",
            "TELAH TERJADI PERAMPOKAN BANK SKALA BESAR DI {LOC}.",
            "PETUGAS DALAM PERJALANAN DAN MELAKUKAN PENANGANAN.",
            "WARGA DIMOHON MENJAUH DARI AREA DEMI KESELAMATAN.",
        },
        hostage = {
            "PERINGATAN!",
            "TERJADI KASUS PENYANDERAAN DI {LOC}.",
            "SITUASI SEDANG DALAM PENANGANAN APARAT KEAMANAN.",
            "WARGA DIMOHON TETAP TENANG DAN MENJAUH DARI LOKASI.",
        },
        terror = {
            "PERINGATAN SERIUS!",
            "TERINDIKASI ADANYA ANCAMAN TERORISME DI {LOC}.",
            "WARGA SEGERA MENCARI TEMPAT AMAN DAN MENGIKUTI ARAHAN PETUGAS.",
            "HINDARI PENYEBARAN INFORMASI YANG TIDAK RESMI.",
        },
        shooting = {
            "PERHATIAN! TERJADI INSIDEN PENEMBAKAN DI AREA {LOC}.",
            "SELURUH WARGA DIMOHON UNTUK SEGERA MENJAUH DARI LOKASI KEJADIAN.",
            "AREA TKP DALAM KEADAAN DARURAT DAN BERBAHAYA. JANGAN MENDEKAT!",
        },
        warning1 = {
            "PERINGATAN PERTAMA KEPADA TERSANGKA!",
            "DALAM PENGEJARAN KEPOLISIAN DI {LOC}",
            "SEGERA MENEPI DAN HENTIKAN KENDARAAN ANDA!",
        },
        warning2 = {
            "PERINGATAN KEDUA KEPADA TERSANGKA!",
            "HENTIKAN KENDARAAN ANDA SEKARANG!",
        },
        warning3 = {
            "PERINGATAN TERAKHIR KEPADA TERSANGKA DALAM PENGEJARAN!",
            "APABILA TIDAK MENGHENTIKAN KENDARAAN,",
            "PETUGAS AKAN MELAKUKAN TINDAKAN TEGAS SESUAI PROSEDUR!",
        },
        clear_3min = {
            "PEMBARUAN STATUS: APABILA DALAM WAKTU 3 MENIT KEDEPAN TIDAK TERDENGAR LAGI SUARA TEMBAKAN DI AREA {LOC}, MAKA KAMI AKAN MENYATAKAN AREA TERSEBUT SUDAH CLEAR.",
        },
        clear_5min = {
            "PEMBARUAN STATUS: APABILA DALAM WAKTU 5 MENIT KEDEPAN TIDAK TERDENGAR LAGI SUARA TEMBAKAN DI AREA {LOC}, MAKA KAMI AKAN MENYATAKAN AREA TERSEBUT SUDAH CLEAR.",
        },
        shooting_clear = {
            "PENGUMUMAN PENTING: INSIDEN PENEMBAKAN DI AREA {LOC} TELAH BERHASIL DITANGANI DAN AREA TERSEBUT DINYATAKAN CLEAR!",
        },
        alert_clear = {
            "STATUS SIAGA TELAH DICABUT DAN SITUASI DINYATAKAN AMAN SERTA TERKENDALI.",
            "TERIMA KASIH ATAS KERJASAMA SELURUH PIHAK.",
        },
    },
}

-- Daftar tombol per tab. "key" merujuk ke isi TEMPLATES di atas.
local BUTTONS = {
    en = {
        operasi = {
            { key = 'admin_open',      label = 'ADMIN SERVICE: OPEN',     color = {0.55, 0.55, 0.55, 1.00} },
            { key = 'admin_close',     label = 'ADMIN SERVICE: CLOSE',    color = {0.45, 0.50, 0.55, 1.00} },
            { key = 'patrol',          label = 'ROUTINE PATROL',          color = {0.14, 0.30, 0.60, 1.00} },
            { key = 'hotline',         label = 'HOTLINE 110',             color = {0.14, 0.30, 0.60, 1.00} },
        },
        darurat = {
            { key = 'store_robbery',   label = 'STORE ROBBERY',           color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'store_pursuit',   label = 'STORE ROBBERY: PURSUIT',  color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'vehicle_pursuit', label = 'VEHICLE PURSUIT',         color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'bank_robbery',    label = 'BANK ROBBERY',            color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'hostage',         label = 'HOSTAGE SITUATION',       color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'terror',          label = 'TERROR THREAT',           color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'shooting',        label = 'SHOOTING INCIDENT',       color = {0.82, 0.20, 0.20, 1.00} },
        },
        lainnya = {
            { key = 'warning1',        label = 'WARNING 1',               color = {0.92, 0.60, 0.15, 1.00} },
            { key = 'warning2',        label = 'WARNING 2',               color = {0.92, 0.60, 0.15, 1.00} },
            { key = 'warning3',        label = 'WARNING 3',               color = {0.92, 0.60, 0.15, 1.00} },
            { key = 'clear_3min',      label = 'CLEAR IN 3 MIN',          color = {0.20, 0.70, 0.45, 1.00} },
            { key = 'clear_5min',      label = 'CLEAR IN 5 MIN',          color = {0.20, 0.70, 0.45, 1.00} },
            { key = 'shooting_clear',  label = 'SHOOTING: CLEAR',         color = {0.20, 0.70, 0.45, 1.00} },
            { key = 'alert_clear',     label = 'ALERT STATUS: CLEAR',     color = {0.20, 0.70, 0.45, 1.00} },
        },
    },

    id = {
        operasi = {
            { key = 'admin_open',      label = 'ADMINISTRASI BUKA',       color = {0.55, 0.55, 0.55, 1.00} },
            { key = 'admin_close',     label = 'ADMINISTRASI TUTUP',      color = {0.45, 0.50, 0.55, 1.00} },
            { key = 'patrol',          label = 'PATROLI RUTIN',           color = {0.14, 0.30, 0.60, 1.00} },
            { key = 'hotline',         label = 'HOTLINE 110',             color = {0.14, 0.30, 0.60, 1.00} },
        },
        darurat = {
            { key = 'store_robbery',   label = 'RAMPOK WARUNG',           color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'store_pursuit',   label = 'RAMPOK WARUNG: KEJAR',    color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'vehicle_pursuit', label = 'PENGEJARAN KENDARAAN',    color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'bank_robbery',    label = 'RAMPOK BANK',             color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'hostage',         label = 'PENYANDERAAN',            color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'terror',          label = 'AKSI TEROR',              color = {0.82, 0.20, 0.20, 1.00} },
            { key = 'shooting',        label = 'PENEMBAKAN',              color = {0.82, 0.20, 0.20, 1.00} },
        },
        lainnya = {
            { key = 'warning1',        label = 'PERINGATAN 1',            color = {0.92, 0.60, 0.15, 1.00} },
            { key = 'warning2',        label = 'PERINGATAN 2',            color = {0.92, 0.60, 0.15, 1.00} },
            { key = 'warning3',        label = 'PERINGATAN 3',            color = {0.92, 0.60, 0.15, 1.00} },
            { key = 'clear_3min',      label = 'CLEAR 3 MENIT',           color = {0.20, 0.70, 0.45, 1.00} },
            { key = 'clear_5min',      label = 'CLEAR 5 MENIT',           color = {0.20, 0.70, 0.45, 1.00} },
            { key = 'shooting_clear',  label = 'PENEMBAKAN CLEAR',        color = {0.20, 0.70, 0.45, 1.00} },
            { key = 'alert_clear',     label = 'SIAGA CLEAR',             color = {0.20, 0.70, 0.45, 1.00} },
        },
    },
}

local TAB_LABELS = {
    en = { operasi = 'OPERATIONS', darurat = 'EMERGENCY', lainnya = 'OTHERS' },
    id = { operasi = 'OPERASI',    darurat = 'DARURAT',    lainnya = 'LAINNYA' },
}

-- ===== Kirim urutan FA: MIC:ON -> isi (jeda 3 detik/baris) -> MIC:OFF =====
-- doSend harus dipanggil DI DALAM lua_thread (memakai wait)
local function doSend(key)
    if not creditReady() then return end
    local lines = TEMPLATES[currentLang] and TEMPLATES[currentLang][key]
    if not lines then return end

    isBusy = true
    updateCurrentZone()              -- lokasi diperbarui tiap kali kirim
    local loc = currentZone

    -- mobil suspect: diisi hanya jika terdeteksi (ter-stream & dekat), selain itu dilewati
    if PURSUIT_KEYS[key] then
        updateCurrentCar()
        local ct = carText(currentLang)
        if ct then
            local copy = {}
            for i, l in ipairs(lines) do copy[i] = l end
            local label = (currentLang == 'id') and 'KENDARAAN TERSANGKA: ' or 'SUSPECT VEHICLE: '
            table.insert(copy, math.min(2, #copy + 1), label .. ct .. '.')
            lines = copy
        end
    end

    sampSendChat('/fa MIC:ON')
    wait(3000)

    for _, line in ipairs(lines) do
        local finalLine = line:gsub('{LOC}', loc)
        sampSendChat('/fa ' .. finalLine)
        wait(3000)
    end

    sampSendChat('/fa MIC:OFF')
    isBusy = false
end

local function sendFaSequence(key)
    if isBusy or not creditReady() then return end
    lua_thread.create(function() doSend(key) end)
end

-- ===== AUTO KIRIM BERKALA (default tiap 3 menit) =====
local autoRepeat   = new.bool(false)   -- centang: tombol yang diklik diulang otomatis
local intervalMin  = new.int(3)        -- jeda antar kiriman (menit)
local autoActive   = false
local autoToken    = 0
local autoRemaining = 0                -- detik menuju kiriman berikutnya
local autoInfo     = ''                -- keterangan tahap (mis. "PERINGATAN 2/3")

local function stopAuto()
    autoActive = false
    autoToken = autoToken + 1
    autoRemaining = 0
    autoInfo = ''
end

-- keys: daftar template yang dikirim berurutan; loop=true -> ulang terus
local function startAuto(keys, loop)
    if not creditReady() then return end
    stopAuto()
    autoActive = true
    local my = autoToken
    lua_thread.create(function()
        local i = 1
        while autoActive and my == autoToken do
            while isBusy do
                wait(200)
                if my ~= autoToken then return end
            end
            autoInfo = ('%d/%d: %s'):format(i, #keys, keys[i])
            doSend(keys[i])
            if my ~= autoToken then return end

            i = i + 1
            if i > #keys then
                if loop then i = 1 else break end
            end

            autoRemaining = intervalMin[0] * 60
            while autoRemaining > 0 do
                wait(1000)
                if my ~= autoToken then return end
                autoRemaining = autoRemaining - 1
            end
        end
        if my == autoToken then
            autoActive = false
            autoRemaining = 0
            autoInfo = ''
        end
    end)
end

local activeTab = 'operasi'

function main()
    while not isSampAvailable() do
        wait(100)
    end

    if not creditOk() then
        sampAddChatMessage('{FF3333}[FA Police] Kredit author diubah/dihapus. Script dinonaktifkan.', -1)
        thisScript():unload()
        return
    end

    sampRegisterChatCommand('fap', function()
        showMenu[0] = not showMenu[0]
        if showMenu[0] then
            updateCurrentZone()
        end
    end)

    sampRegisterChatCommand('fapstop', function()
        stopAuto()
        sampAddChatMessage('{FFFFFF}[FA Police] {AAAAAA}Auto kirim dihentikan.', -1)
    end)

    sampAddChatMessage('{FFFFFF}[FA Police] {AAAAAA}Script by {FFD700}' .. AUTHOR, -1)
    creditShownLogin = true
    sampAddChatMessage('{FFFFFF}[FA Police] {AAAAAA}Ketik /fap untuk membuka menu, /fapstop untuk hentikan auto.', -1)

    while true do
        wait(500)
        if not creditOk() then
            stopAuto()
            thisScript():unload()
            return
        end
        if showMenu[0] then
            updateCurrentZone()
            updateCurrentCar()
        end
    end
end

-- ===== Render GUI (mimgui) =====
imgui.OnFrame(
    function() return showMenu[0] end,
    function(player)
        if not creditOk() then showMenu[0] = false return end

        -- Ukuran window menyesuaikan resolusi layar (PC & Android)
        local io = imgui.GetIO()
        local screenW, screenH = io.DisplaySize.x, io.DisplaySize.y
        local winW = math.max(320, math.min(380, screenW - 24))
        local winH = math.max(420, math.min(760, screenH - 40))

        imgui.SetNextWindowSize(imgui.ImVec2(winW, winH), imgui.Cond.FirstUseEver)

        imgui.PushStyleColor(imgui.Col.WindowBg, imgui.ImVec4(0.07, 0.08, 0.11, 0.98))
        imgui.PushStyleColor(imgui.Col.TitleBg, imgui.ImVec4(0.05, 0.06, 0.08, 1.00))
        imgui.PushStyleColor(imgui.Col.TitleBgActive, imgui.ImVec4(0.10, 0.20, 0.42, 1.00))
        imgui.PushStyleColor(imgui.Col.Border, imgui.ImVec4(0.25, 0.28, 0.35, 0.60))
        imgui.PushStyleColor(imgui.Col.FrameBg, imgui.ImVec4(0.14, 0.15, 0.19, 1.00))
        imgui.PushStyleColor(imgui.Col.FrameBgHovered, imgui.ImVec4(0.18, 0.19, 0.24, 1.00))
        imgui.PushStyleColor(imgui.Col.Text, imgui.ImVec4(0.92, 0.93, 0.95, 1.00))

        imgui.Begin(u8('FA POLICE MENU  |  by ' .. AUTHOR), showMenu)

        -- Tab: OPERASI / DARURAT / LAINNYA
        local labels = TAB_LABELS[currentLang]
        local tabs = { 'operasi', 'darurat', 'lainnya' }
        local tabWidth = (winW - 28 - 16) / 3

        for idx, tabKey in ipairs(tabs) do
            local active = activeTab == tabKey
            local col = active and imgui.ImVec4(0.14, 0.32, 0.62, 1.00) or imgui.ImVec4(0.16, 0.17, 0.21, 1.00)
            local colHover = active and imgui.ImVec4(0.18, 0.36, 0.68, 1.00) or imgui.ImVec4(0.22, 0.23, 0.28, 1.00)
            imgui.PushStyleColor(imgui.Col.Button, col)
            imgui.PushStyleColor(imgui.Col.ButtonHovered, colHover)
            if imgui.Button(u8(labels[tabKey]), imgui.ImVec2(tabWidth, 32)) then
                activeTab = tabKey
            end
            imgui.PopStyleColor(2)
            if idx < #tabs then imgui.SameLine() end
        end

        imgui.Dummy(imgui.ImVec2(0, 2))

        -- Toggle bahasa: EN / ID
        local enColor = currentLang == 'en' and imgui.ImVec4(0.14, 0.32, 0.62, 1.00) or imgui.ImVec4(0.16, 0.17, 0.21, 1.00)
        local idColor = currentLang == 'id' and imgui.ImVec4(0.14, 0.32, 0.62, 1.00) or imgui.ImVec4(0.16, 0.17, 0.21, 1.00)
        local halfWidth = (winW - 28 - 8) / 2

        imgui.PushStyleColor(imgui.Col.Button, enColor)
        if imgui.Button(u8'EN', imgui.ImVec2(halfWidth, 26)) then
            currentLang = 'en'
        end
        imgui.PopStyleColor()

        imgui.SameLine()

        imgui.PushStyleColor(imgui.Col.Button, idColor)
        if imgui.Button(u8'ID', imgui.ImVec2(halfWidth, 26)) then
            currentLang = 'id'
        end
        imgui.PopStyleColor()

        imgui.Dummy(imgui.ImVec2(0, 6))

        -- Info lokasi + status pengiriman
        imgui.TextColored(imgui.ImVec4(0.55, 0.75, 1.00, 1.00), u8((currentLang == 'id' and 'LOKASI: ' or 'LOCATION: ') .. currentZone))
        if isBusy then
            imgui.SameLine()
            imgui.TextColored(imgui.ImVec4(1.00, 0.65, 0.15, 1.00), u8(currentLang == 'id' and '(mengirim...)' or '(sending...)'))
        end

        do
            local ct = carText(currentLang)
            local label = (currentLang == 'id') and 'MOBIL TERDETEKSI: ' or 'DETECTED VEHICLE: '
            if ct then
                imgui.TextColored(imgui.ImVec4(0.55, 0.95, 0.65, 1.00), u8(label .. ct))
            else
                imgui.TextColored(imgui.ImVec4(0.55, 0.58, 0.65, 1.00), u8(label .. '-'))
            end
        end

        imgui.Dummy(imgui.ImVec2(0, 2))
        imgui.Separator()
        imgui.Dummy(imgui.ImVec2(0, 4))

        -- Panel AUTO
        local id = currentLang == 'id'
        imgui.TextColored(imgui.ImVec4(1.00, 0.85, 0.20, 1.00), u8(id and 'AUTO KIRIM' or 'AUTO SEND'))
        imgui.PushItemWidth(-1)
        imgui.SliderInt(u8'##intervalMin', intervalMin, 1, 10, u8(id and 'Jeda: %d menit' or 'Interval: %d min'))
        imgui.PopItemWidth()
        imgui.Checkbox(u8(id and 'Ulangi tombol yang diklik tiap jeda' or 'Repeat clicked button every interval'), autoRepeat)

        imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.92, 0.60, 0.15, 1.00))
        imgui.PushStyleColor(imgui.Col.Text, imgui.ImVec4(0.05, 0.05, 0.05, 1.00))
        if imgui.Button(u8(id and 'AUTO PENGEJARAN: PERINGATAN 1 > 2 > 3' or 'AUTO PURSUIT: WARNING 1 > 2 > 3'), imgui.ImVec2(-1, 34)) then
            startAuto({ 'warning1', 'warning2', 'warning3' }, false)
        end
        imgui.PopStyleColor(2)

        if autoActive then
            local m, sec = math.floor(autoRemaining / 60), autoRemaining % 60
            imgui.TextColored(imgui.ImVec4(0.30, 0.90, 0.50, 1.00), u8(
                (id and 'AUTO AKTIF ' or 'AUTO ACTIVE ') .. autoInfo ..
                (autoRemaining > 0 and ('  |  ' .. (id and 'berikutnya ' or 'next in ') .. ('%d:%02d'):format(m, sec)) or '')))
            imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(0.75, 0.15, 0.15, 1.00))
            if imgui.Button(u8(id and 'STOP AUTO' or 'STOP AUTO'), imgui.ImVec2(-1, 30)) then
                stopAuto()
            end
            imgui.PopStyleColor()
        end

        imgui.Dummy(imgui.ImVec2(0, 2))
        imgui.Separator()
        imgui.Dummy(imgui.ImVec2(0, 4))

        imgui.TextColored(imgui.ImVec4(0.60, 0.63, 0.70, 1.00), u8(labels[activeTab]))
        imgui.Dummy(imgui.ImVec2(0, 4))

        local items = (BUTTONS[currentLang] and BUTTONS[currentLang][activeTab]) or {}
        for _, item in ipairs(items) do
            local c = item.color
            imgui.PushStyleColor(imgui.Col.Button, imgui.ImVec4(c[1], c[2], c[3], c[4]))
            imgui.PushStyleColor(imgui.Col.ButtonHovered, imgui.ImVec4(
                math.min(c[1] + 0.08, 1),
                math.min(c[2] + 0.08, 1),
                math.min(c[3] + 0.08, 1),
                c[4]
            ))
            imgui.PushStyleColor(imgui.Col.ButtonActive, imgui.ImVec4(
                math.max(c[1] - 0.08, 0),
                math.max(c[2] - 0.08, 0),
                math.max(c[3] - 0.08, 0),
                c[4]
            ))
            imgui.PushStyleColor(imgui.Col.Text, imgui.ImVec4(1, 1, 1, 1))

            if imgui.Button(u8(item.label), imgui.ImVec2(-1, 38)) then
                if autoRepeat[0] then
                    startAuto({ item.key }, true)      -- kirim sekarang, ulang tiap jeda
                elseif not isBusy then
                    sendFaSequence(item.key)
                end
            end

            imgui.PopStyleColor(4)
            imgui.Dummy(imgui.ImVec2(0, 4))
        end

        -- Kredit author (wajib tampil)
        imgui.Separator()
        imgui.TextColored(imgui.ImVec4(0.60, 0.63, 0.70, 1.00), u8'Script by')
        imgui.SameLine()
        imgui.TextColored(imgui.ImVec4(1.00, 0.84, 0.00, 1.00), u8(AUTHOR))
        creditShownMenu = true

        imgui.End()

        imgui.PopStyleColor(7)
    end
)