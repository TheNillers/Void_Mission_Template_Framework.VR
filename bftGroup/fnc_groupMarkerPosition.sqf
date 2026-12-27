// Average distinct map positions near the leader. Occupants sharing a vehicle
// position count once. Both the player map and OCAP use this calculation.
params ["_group", ["_maxDistance", 100]];
private _leader = leader _group;
if (isNull _leader) exitWith {[]};
private _positions = [];
{
    if (_leader distance _x <= _maxDistance) then {
        _positions pushBackUnique ((getPos _x) select [0, 2]);
    };
} forEach units _group;
if (_positions isEqualTo []) exitWith {[]};
private _sum = [0, 0];
{_sum = _sum vectorAdd _x} forEach _positions;
_sum vectorMultiply (1 / count _positions)
