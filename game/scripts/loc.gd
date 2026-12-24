class_name Loc
extends RefCounted
## English text for Chapter 1.
static var lang := "en"

static func t(key: String) -> String:
	if not T.has(key): return key
	return T[key]

static func speaker(key: String) -> String:
	return t("spk_" + key)

const T := {
	# ---- menus
	"title_sub": "Every jump, the galaxy grows older.",
	"m_new": "Begin Journey",
	"m_chapters": "Chapters",
	"m_settings": "Settings",
	"m_quit": "Quit",
	"m_resume": "Resume",
	"m_restart": "Restart Chapter",
	"m_title": "Back to Title",
	"m_back": "Back",
	"s_lang": "Language",
	"s_sens": "Mouse Sensitivity",
	"s_invert": "Invert Y",
	"s_quality": "Graphics Quality",
	"s_volume": "Master Volume",
	"s_full": "Fullscreen",
	"q_high": "High", "q_med": "Medium", "q_low": "Low",
	"on": "On", "off": "Off",
	"paused": "Paused",
	"click_resume": "Click to continue",
	"loading": "Jumping…",
	"chapter": "Chapter %s",
	"years_passed": "Time elapsed outside: %s",

	# ---- prompts
	"p_talk": "Talk", "p_use": "Use", "p_scan": "Scan", "p_take": "Take",
	"p_enter": "Enter", "p_hold": "Hold", "p_breach": "Plant breach charge",
	"p_sit": "Sit", "p_board": "Board", "p_jump": "Engage jump",
	"p_read": "Read", "p_inspect": "Inspect",
	"p_dock": "Request auto-docking", "p_slow": "Slow down to dock", "p_skip": "Skip",
	"p_view": "Camera", "p_autodock": "Auto-dock", "p_menu": "Menu", "autopilot": "AUTOPILOT",
	"press_b": "Press B to continue",
	"hint_move": "WASD move · Shift sprint · F interact",
	"hint_fly": "Mouse steers (it centres itself) · W/S throttle · A/D roll",
	"c1_log": "Hold for mission log",
	"c1_cost": "Outbound  ·  All systems nominal",
	"c1_charge": "Hold 2s for auto-cruise",
	"c1_outbound": "Departing the relay",
	"hint_fp": "WASD thrust · Space/Ctrl up/down · LMB fire · R reload · F interact",
	"hint_fleet": "Hold RMB to lock · 1 Gravity sling · 2 Decoy · 3 Main lance",
	"hint_map": "Click a region to inspect · then press Jump",

	# ---- speakers
	"spk_vasquez": "Dock Chief Vasquez", "spk_juno": "Juno (bartender)", "spk_customs": "Customs Officer",
	"spk_bram": "Bram (old pilot)", "spk_ines": "Ines (florist)", "spk_pell": "Pell (seed seller)", "spk_tamsin": "Tamsin (café)", "spk_local": "Resident", "spk_hawker": "Tess (skewer vendor)", "spk_ctrl": "Dock Controller Asan", "spk_mech": "Mechanic", "spk_patron": "Patron",
	"spk_kid": "Perry (ship spotter)", "spk_vendor": "Vendor Gido", "spk_log": "Archive",
	"spk_cook": "Suri, noodle cook",
	"side_title": "Side jobs & finds",
	"c1_autocap": "Docking beam has us. Autopilot engaged: sit back and enjoy the approach.",
	"spk_cap": "Captain", "spk_hale": "Commander Hale", "spk_orin": "ORIN (ship AI)",
	"spk_vos": "Vos, Supplier", "spk_mercer": "Mercer", "spk_eileen": "Eileen",
	"spk_kevin": "Kevin", "spk_renn": "Renn", "spk_mira": "Mira", "spk_tao": "Tao",
	"spk_record": "Black box", "spk_ruin": "Archive",
	"name_renn": "Renn", "name_mira": "Mira", "name_tao": "Tao",

	# ---- chapter 1: cockpit
	"c1_name": "Courier Run",
	"c1_o1": "Reach the High Council relay",
	"c1_o1b": "Dock at Bay 3",
	"c1_o2": "Speak with the Commander", "c1_landed": "Clamps engaged. The ramp is down, Captain. Commander Hale is waiting on the deck.", "c1_o2a": "Disembark down the cargo ramp", "c1_o2b": "When you're ready, return to the bridge and take the helm", "c1_ramp": "Cargo ramp", "c1_helm": "Helm", "p_helm": "Take the helm", "c1_cfg": "Switching to landing configuration. Wings folding, gear down.", "c1_undock": "Ramp sealed. Lifting off.",
	"c1_bay": "Bay 3",
	"c1_dock": "Relay control has cleared us for Bay 3. Request auto-docking whenever you're ready.",
	"c1_ch": "Approach rings acquired. Riding the beam in. Hands off the stick.", "c1_ap": "Autopilot has control. Joining the Bay 3 approach corridor.",
	"c1_o3": "Engage auto-cruise",
	"c1_l1": "Relay beacon locked. Frontier Station Alpha: 2.3 light-years.",
	"c1_l2": "You're seven years late, Captain. For us, anyway. For you it's been, what, a few hours?",
	"c1_l3": "That's what jumping does. What's the cargo?",
	"c1_l4": "One sealed message, for Alpha. The outer colonies are going quiet one by one. The Council needs to know why.",
	"c1_l5": "By the time I arrive, another eleven years will have passed.",
	"c1_l6": "That's why it's you. Nobody is better at goodbyes. Now get moving, Captain.",
	"c1_l7": "Clear of the relay. All systems nominal. Hold [Space] to engage auto-cruise.",
	"c1_dist": "2.3 LY",
	"c1_relay": "High Council Relay",

	"credits": "REDSHIFT · Vertical Slice\n\nThank you for playing",
}
