tell application "System Events"
	tell process "ControlCenter"
		set n to count of menu bar items of menu bar 1
		repeat with i from 1 to n
			set d to description of menu bar item i of menu bar 1
			if d contains "控制中心" or d contains "Control Center" then
				click menu bar item i of menu bar 1
				return
			end if
		end repeat
	end tell
end tell
