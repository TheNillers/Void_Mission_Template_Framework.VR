// One local replay marker per playable group, across all factions.
// Start from initServer. Never draw these markers on a listen host's map.
if (!isDedicated || {!isServer}) exitWith {};
if (isNil "OCAP_recorder_fnc_handleMarkers" && {isNil "OCAP_listener_markers"}) exitWith {};
if (missionNamespace getVariable ["VMF_ocapWorkerStarted", false]) exitWith {};
VMF_ocapWorkerStarted = true;
params [["_interval", 1], ["_maxDistance", 100]];

// OCAP installs its event handlers after CBA settings initialize.
waitUntil {
    sleep 1;
    !isNil "OCAP_listener_markers" || {time > 120}
};
if (isNil "OCAP_listener_markers") exitWith {
    diag_log "[VMF OCAP] No marker listener. Server tracking skipped.";
};

// New versions cache the list. Older releases read the CBA setting directly.
private _excluded = missionNamespace getVariable ["OCAP_recorder_excludeMarkerList", []];
if (isNil "OCAP_recorder_excludeMarkerList") then {
    _excluded = parseSimpleArray (missionNamespace getVariable ["OCAP_settings_excludeMarkerFromRecord", "[]"]);
};
private _matches = {
    params ["_name"];
    (_excluded findIf {_x isEqualType "" && {_name find _x >= 0}}) >= 0
};
if (!(["VMF_BFT_GROUP_"] call _matches) || {["VMF_OCAP_GROUP_"] call _matches}) exitWith {
    diag_log "[VMF OCAP] Server tracking skipped. Exclude VMF_BFT_GROUP_ and VMF_BFT_TEAM_ but allow VMF_OCAP_GROUP_.";
};
if !(["VMF_BFT_TEAM_"] call _matches) then {
    diag_log "[VMF OCAP] Add VMF_BFT_TEAM_ to suppress individual team markers.";
};
diag_log "[VMF OCAP] Dedicated group tracking ready.";

private _tracked = [];
private _serial = 0;
private _session = -1;
while {true} do {
    private _start = missionNamespace getVariable ["OCAP_recorder_startTime", -1];
    if !(_start isEqualTo _session) then {
        {deleteMarkerLocal (_x select 1)} forEach _tracked;
        _tracked = [];
        _session = _start;
    };
    // Preserve tracks during pauses. Allow OCAP's initial marker scan to finish.
    if (_start >= 0 && {time - _start >= 2} && {missionNamespace getVariable ["OCAP_recorder_recording", false]}) then {
        private _groups = [];
        {
            private _group = group _x;
            if (!isNull _group && {side _group in [west, east, independent, civilian]} && {!isNull leader _group}) then {
                _groups pushBackUnique _group;
            };
        } forEach playableUnits;

        for "_i" from (count _tracked - 1) to 0 step -1 do {
            (_tracked select _i) params ["_group", "_name", "_side"];
            if (isNull _group || {!(_group in _groups)} || {side _group != _side}) then {
                deleteMarkerLocal _name;
                _tracked deleteAt _i;
            };
        };

        {
            private _group = _x;
            private _pos = [_group, _maxDistance] call VMF_fnc_groupMarkerPosition;
            if (_pos isEqualTo []) then {continue};
            ([_group] call VMF_fnc_groupMarkerStyle) params ["_type", "_color", "_label"];
            private _index = _tracked findIf {(_x select 0) isEqualTo _group};
            private _name = "";
            if (_index < 0) then {
                // Do not reuse names while OCAP has delayed creation events pending.
                _serial = _serial + 1;
                _name = createMarkerLocal [format ["VMF_OCAP_GROUP_%1", _serial], _pos, 1, leader _group];
                if (_name == "") then {continue};
                _name setMarkerShapeLocal "ICON";
                _tracked pushBack [_group, _name, side _group];
            } else {
                _name = (_tracked select _index) select 1;
            };
            if (markerType _name != _type) then {_name setMarkerTypeLocal _type};
            if (markerColor _name != _color) then {_name setMarkerColorLocal _color};
            if (markerText _name != _label) then {_name setMarkerTextLocal _label};
            if (((markerPos _name) select [0, 2]) isNotEqualTo _pos) then {
                _name setMarkerPosLocal _pos;
            };
        } forEach _groups;
    };
    sleep (_interval max 1);
};
