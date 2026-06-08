--[[
 * Addons - Copyright (c) 2025 Ashita Development Team
 * Contact: https://www.ashitaxi.com/
 * Contact: https://discord.gg/Ashita
 *
 * This file is part of Ashita.
 *
 * Ashita is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * Ashita is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with Ashita.  If not, see <https://www.gnu.org/licenses/>.
 *
 * Modified: [06/06/2026] by [Abhinatha]

--]]

addon.name      = 'freemem';
addon.author    = 'atom0s-customized by abhinatha';
addon.version   = '99.0';
addon.desc      = 'Memory cleanup. Trims on zone-in and on a fixed-30-minute interval.';
addon.link      = 'https://ashitaxi.com/';

local ffi  = require 'ffi';
local chat = require 'chat';

ffi.cdef[[
    typedef long BOOL;
    typedef void* HANDLE;
    typedef unsigned long ULONG_PTR;
    typedef ULONG_PTR SIZE_T;
    HANDLE GetCurrentProcess(void);
    BOOL SetProcessWorkingSetSize(HANDLE hProcess, SIZE_T dwMinimumWorkingSetSize, SIZE_T dwMaximumWorkingSetSize);
]];

-- Auto-trim interval, in seconds.
local INTERVAL = 30 * 60;

-- Delay after zoning before trimming, in seconds.
local ZONE_DELAY = 30;

-- 0x0A: incoming zone-in packet.
local PACKET_ZONE_IN = 0x0A;

local state = {
    last    = 0,
    pending = nil,
};

local function freemem(reason)
    ffi.C.SetProcessWorkingSetSize(ffi.C.GetCurrentProcess(), -1, -1);
    state.last = os.clock();
    print(chat.header(addon.name):append(chat.message(('memory trimmed (%s)'):format(reason))));
end

ashita.events.register('load', 'load_cb', function ()
    freemem('startup');
end);

ashita.events.register('d3d_present', 'present_cb', function ()
    local now = os.clock();
    if (state.pending ~= nil and now >= state.pending) then
        state.pending = nil;
        freemem('zone');
    end
    if (now - state.last >= INTERVAL) then
        freemem('interval');
    end
end);

ashita.events.register('packet_in', 'packet_in_cb', function (e)
    if (e.id == PACKET_ZONE_IN) then
        state.pending = os.clock() + ZONE_DELAY;
    end
end);
