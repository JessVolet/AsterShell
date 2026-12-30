// First match wins. Curated roles take precedence over these name rules.
export const categories = [
  ["power", /^(battery|power|bolt|electric|charging|energy|flash_on|flash_off|bedtime|snooze)/],
  ["network", /^(wifi|wifi_|bluetooth|ethernet|lan$|vpn|network|signal_|router|cell_|public$|airplanemode|cast|cable)/],
  ["security", /^(lock|key$|security|shield|fingerprint|privacy|verified|password|login|logout|account|visibility)/],
  ["notification", /^(notifications|notification|do_not_disturb|alarm|warning|error|info$|report|campaign|announcement)/],
  ["input", /^(sports_esports|videogame|game|controller|keyboard|mouse|touch|gesture|joystick|vibrat|dialpad|gamepad)/],
  ["media", /^(audio|volume|mic|music|play|pause|stop|skip|shuffle|repeat|speaker|head|album|movie|video|videocam|camera|radio|equalizer|record|screenshot|fiber_|subtitles|surround|queue|fast_forward|fast_rewind)/],
  ["appearance", /^(palette|color|wallpaper|image|photo|brightness|dark_mode|light_mode|contrast|blur|layers|animation|style|brush|format_|text_|font|gradient|accessibility|theme)/],
  ["storage", /^(storage|save|folder|file|insert_drive|sd_|usb|hard_drive|cloud|download|upload|archive|unarchive|eject|drive_|delete|inventory)/],
  ["library", /^(library|collections|bookmark|favorite|grid|view_|sort|filter|search|manage_search|emoji_events|category|apps|dashboard)/],
  ["communication", /^(chat|mail|send|call|message|forum|comment|contacts|contact|alternate_email|rss|mark_email|sms)/],
  ["people", /^(person|people|group|face|supervisor|badge|man$|woman$|child|family|self_improvement|accessibility_new)/],
  ["navigation", /^(arrow|chevron|expand|menu|close|add|remove|check|navigate|first_page|last_page|home$|more_|refresh|undo|redo|open_|launch|fullscreen|subdirectory|unfold|swap|keyboard_arrow)/],
  ["maps", /^(map|place|location|directions|navigation|near_me|my_location|explore|route|pin_drop|terrain|flight|travel)/],
  ["transport", /^(directions_|train|tram|bus|car|local_|commute|subway|motorcycle|traffic|airport|flight|two_wheeler|pedal_bike)/],
  ["weather", /^(weather|wb_|ac_unit|umbrella|water|thunderstorm|sunny|cloud|thermostat|grain|air$|fog)/],
  ["commerce", /^(shopping|shop|store|payment|payments|credit|money|attach_money|account_balance|receipt|sell|price|redeem|savings|wallet)/],
  ["health", /^(medical|health|healing|hearing|favorite|monitor_heart|vaccines|psychology|medication|coronavirus|fitness|sports_|sick)/],
  ["system", /^(settings|build|engineering|memory|devices|device_|computer|desktop|monitor|screen|terminal|code|developer|system|tune|extension|api|security_update|speed|language|calendar|schedule|schedule_|history|timer|watch|access_time)/],
  ["places", /^(location_city|business|apartment|house|hotel|restaurant|local_|school|museum|castle|church|park|place)/],
  ["editor", /^(edit|create|draw|crop|rotate|flip|title|text|align|content_|gesture|straighten|select|spellcheck|font|border)/]
]

// Broader categories for icons outside the shell's primary domains.
categories.push(
    ["numbers", /^([0-9]|numbers$|percent$|calculate$|functions$|score$)/],
    ["analytics", /^(analytics|area_chart|assessment|bar_chart|bubble_chart|candlestick|chart|data_|dataset|graph|insights|insert_chart|pie_chart|query_stats|scatter_plot|show_chart|stacked_|timeline|trending|ssid_chart|leaderboard|poll$|model_training)/],
    ["documents", /^(abc$|article|assignment|book|description|document|drafts|feed$|file|find_in_page|insert_page|label|newspaper|note|notes|pages|post_|read_more|receipt|request_page|restore_page|sticky_note|subject|summarize|task|toc$|topic|transcribe|view_headline)/],
    ["devices", /^(adb$|android$|aod$|app_|browser|cast|connected_tv|control_point|desktop|device|display|dock|earbuds|fit_screen|game|hardware|home_max|home_mini|important_devices|install_|laptop|live_tv|mobile|monitor|phone|phonelink|picture_in_picture|reset_tv|smart_|smartphone|tablet|tv$|tv_off|watch|web|stay_|space_dashboard|splitscreen)/],
    ["development", /^(adf_|ads_|ad_units|api$|architecture|bug_report|cached|code|commit|css$|data_|dns$|domain|enhanced_encryption|engineering|extension|html$|http|hub$|integration|interpreter|javascript|join_|merge|php$|polymer|schema|source|terminal|token|troubleshoot|update|upgrade|vpn)/],
    ["editing", /^(adjust|aspect_ratio|auto_|branding|cancel$|center_focus|change_|clear|compare|control_point|copy_|crop|deblur|dehaze|density_|design_|difference|disabled_|drag_|edit|exposure|flip|format|gradient|hdr|height|highlight|horizontal_|insert_|invert_|landscape|lens|line_|linear_|looks|margin|mode_edit|opacity|panorama|pattern|photo|picture|preview|rotate|scale|shape_|straighten|text_|texture|tonality|vertical_|wallpaper|zoom)/],
    ["time", /^(access_alarm|alarm|av_timer|calendar|date_|event|history|hourglass|next_week|schedule|schedule_|time|timer|today|upcoming|watch|watch_|watch_later|update|watch_later|punch_clock)/],
    ["tools", /^(admin_panel|adf_|build|bug|cleaning|construction|design_services|engineering|factory|handyman|hardware|healing|home_repair|hvac|plumbing|precision_|print|scanner|settings|support|tire_repair|tools|construction|miscellaneous_services|rule|safety_|science|tune)/],
    ["science", /^(biotech|co2$|data_|engineering|explore|functions|gps_|grain|hub$|iso$|lens|memory|model_training|precision_|psychology|query_builder|radar|satellite|science|sensors|shape_line|solar_power|speed|scatter|tungsten|track_changes|transform|trip_origin)/],
    ["food", /^(agriculture|bakery|bento|breakfast|cake|coffee|cookie|delivery_dining|dining|dinner|donut|egg|fastfood|flatware|food|free_breakfast|icecream|kebab|kitchen|liquor|lunch|outdoor_grill|ramen|rice|restaurant|soup|takeout|tapas|set_meal|wine)/],
    ["nature", /^(beach|cloud|compost|cyclone|eco|fireplace|forest|grass|landscape|landslide|nature|park|pets|severe_|snow|solar|storm|terrain|thunderstorm|tsunami|water|wb_|wildlife|yard)/],
    ["buildings", /^(apartment|architecture|balcony|bath|bedroom|bungalow|cabin|castle|church|construction|cottage|door|elevator|escalator|floor|fort|garage|home|hotel|house|king_bed|living|mosque|museum|night_shelter|other_houses|real_estate|room|roofing|school|synagogue|temple|villa)/],
    ["travel", /^(airline|airplane|airport|airports|alt_route|anchor|boat|cabin|connecting_airports|departure_board|flight|follow_the_signs|luggage|maps|nearby|rv_|signpost|sailing|tour|travel|trip|turn_|u_turn|vacation)/],
    ["sports", /^(all_out|casino|catching_pokemon|fitness|golf|hiking|ice_skating|kayaking|kitesurfing|military_tech|nordic_walking|paragliding|rowing|run_circle|running|scuba|scoreboard|skate|sledding|snowboard|snowmobile|snowshoe|sports|stadium|surfing|sailing|tennis|toys|trophy)/],
    ["symbols", /^(adjust|attribution|auto_awesome|ballot|beenhere|block$|circle|clear|copyright|diamond|done|emoji|explicit|flag|grade|hexagon|label|looks|more$|numbers|pentagon|percent|priority|question|rectangle|recycling|sentiment|shape|star|thumb|toggle|token|verified|warning)/],
    ["accessibility", /^(accessible|accessibility|assist|blind|hearing|help|interpreter|sign_language|social_distance|support_agent|visibility|wheelchair)/],
    ["actions", /^(all_|attach|backspace|cancel|change|check|compare|confirm|control|create|delete|done|drag|exit|fact_check|find|help|import|link|low_priority|maximize|merge|move|open|pan_tool|pin|publish|redo|remove|restore|rule|save|search|select|share|shortcut|sort|swap|sync|undo|unfold|upload|vertical|visibility)/],
    ["shopping", /^(account_balance|atm|attach_money|balance|credit|currency|discount|euro|inventory|loyalty|monetization|paid|payment|point_of_sale|price|redeem|sell|shopping|store|wallet)/],
    ["travel", /^(local_|transit_|directions_|train|tram|subway|bus|car_|motorcycle|taxi|traffic|transport)/]
)
categories.push(
    ["network", /^(airplay|broadcast_|connect_|[a-z0-9_]*mobiledata|nfc$|nat$|private_connectivity|portable_wifi|public_off|sim_card|offline_|online_|sync_|satellite)/],
    ["security", /^(assured_workload|approval|gpp_|key_off|no_encryption|no_accounts|no_cell|perm_|policy|phishing|manage_accounts|remember_me|safety_|supervised_user)/],
    ["media", /^(art_track|autofps|burst_mode|chrome_reader_mode|disc_|duo$|dvr$|edgesensor_|featured_|gif|hd$|hevc|high_quality|hls|lyrics|macro_|media_|monochrome_|motion_photos|noise_|ondemand_video|piano|podcasts|raw_|replay|ring_volume|shutter_speed|slideshow|slow_motion|spatial_|stream|switch_video|voice_|voicemail|youtube_)/],
    ["communication", /^(email|fax|feedback|handshake|inbox|mark_|markunread|missed_video|mms|outbox|quickreply|reply|rsvp|sip$|subscriptions|unsubscribe|voice_chat|sms|dialer_)/],
    ["appearance", /^(broken_image|browse_gallery|clean_hands|compress|dirty_lens|hide_image|light$|lightbulb|mode$|mode_night|nightlight|portrait|shower|smoke_free|vignette|vrpano|width_|window$|wrap_text|wysiwyg|short_text|type_specimen|outline|rounded_corner)/],
    ["devices", /^(desk$|deck$|display_|flash_|flashlight|hardware|home_work|input$|light$|mode_fan|mode_standby|nest_cam|outlet|output$|present_to_all|sensor_|smart_|tablet|window|workspaces|tv$|install_|print|scanners|qr_code|scanner|toll$)/],
    ["health", /^(baby_|bloodtype|clean_hands|crisis_alert|elderly|emergency|fitbit|hearing|heart_|mediation|mood|sanitizer|soap|stroller|transgender|volunteer|where_to_vote)/],
    ["transport", /^(bike_|connecting_airports|fire_truck|moped|railway|roundabout|ramp_|transfer_within|tire_repair|minor_crash|no_crash|time_to_leave|west$|east$|north|south|straight$)/],
    ["places", /^(chair|chalet|curtains|foundation|holiday_village|meeting_room|nightlife|nights_stay|spa$|stairs|warehouse|weekend|wc$|gite$|hotel|bed$|single_bed|king_bed|crib|fence|fence|hot_tub|roller_shades|countertops|office|work$|work_|workspace)/],
    ["editor", /^(autorenew|batch_prediction|cases|co_present|deselect|dynamic_|fork_left|fork_right|grading|hide_source|incomplete_circle|indeterminate_check|legend_toggle|loupe|mode_|moving|padding|pageview|reorder|segment|subscript|superscript|tab|tag|text|title|visual|view_|widgets|unpublished)/],
    ["tools", /^(build|cleaning|construction|dangerous|dry|engineering|factory|fire_|gavel|gas_meter|handyman|heat_pump|hardware|hvac|iron|leak_|oil_|pest_|plumbing|precision_|propane|recycling|repair|safety_|tire_|tools|wind_power)/],
    ["science", /^(adf_|adjust|altitude|auto_|compass_calibration|data_|edgesensor_|flare|flaky|flutter|gps_|hive|iso$|lightbulb|linear_|lens_|memory|model_|polyline|polymer|query_|radar|raw_|satellite|scanner|sensor|shutter_speed|ssid_chart|track_changes|transform)/],
    ["documents", /^(approval|cases|chrome_reader_mode|class$|dynamic_form|fax|grading|how_to_reg|how_to_vote|inbox|interests|list$|list_alt|new_label|pending|print|quiz|rate_review|reviews|rule|snippet_folder|table_|task|toc$|verified)/],
    ["nature", /^(agriculture|attractions|hail|flood|forest|nature|park|pest|snow|storm|tornado|tsunami|volcano|waves|whatshot|wind_power)/],
    ["time", /^(autorenew|mode_night|next_plan|pending|schedule|time_|timelapse|update|upcoming|watch)/],
    ["food", /^(blender|coffee|brunch|gastronomy|kebab|ramen|rice|soup|tapas|takeout)/],
    ["development", /^(adf_|data_|generating_tokens|logo_dev|model_training|source|token|translate)/],
    ["symbols", /^(celebration|diversity_|fmd_|gesture|hexagon|outlined_flag|qr_code|sos|square|star|toggle|topic|try$|width_)/],
    ["accessibility", /^(back_hand|front_hand|front_hand|input|live_help|pan_tool|sign_language|switch_access|tty|waving_hand)/],
    ["actions", /^(airplay|attach|backpack|double_arrow|forward|free_cancellation|get_app|import|loop|maximize|minimize|multiple_stop|outbound|pin|present_to_all|push_pin|recommend|reduce_capacity|restore|save|share|shortcut|swap|turned_in|unfold)/],
    ["people", /^(boy|elderly|female|girl|male|man_|mediation|mood|pregnant|recent_actors|sentiment|transgender|volunteer|woman_)/],
    ["sports", /^(fitness|hiking|military_tech|run_|scoreboard|skate|sports|surfing|toys)/],
    ["places", /^(celebration|festival|meeting_room|nightlife|room_|spa$|stadium|theater|theaters|vaping_rooms|weekend)/],
    ["transport", /^(airplane|anchor|bike|elevator|escalator|ev_station|fire_truck|flight|moped|ramp_|route|straight|taxi|toll)/]
)
categories.push(
    ["storage", /^(backup|repartition|sd$)/],
    ["notification", /^(do_disturb|new_releases|tips_and_updates)/],
    ["security", /^(do_not_|not_accessible|not_interested|not_listed_location|wrong_location|masks|no_)/],
    ["development", /^(g_translate|manage_history|plagiarism|request_quote|strikethrough|switch_account)/],
    ["analytics", /^(multiline_chart|pivot_table_chart|on_device_training)/],
    ["media", /^(mp$|pix$|tap_and_play|ios_share)/],
    ["symbols", /^(details|fluorescent|party_mode|space_bar|spoke)/],
    ["transport", /^(downhill_skiing|roller_skating)/],
    ["places", /^(corporate_fare|pool|smoking_rooms)/],
    ["power", /^(restart_alt|production_quantity_limits)/]
)
categories.push(
    ["input", /^(swipe|switch_left|switch_right|switch_camera)/],
    ["development", /^(rtt|not_started)/],
    ["appearance", /^(wash|vape_free)/],
    ["symbols", /^(cruelty_free|plus_one)/],
    ["transport", /^(streetview)/],
    ["media", /^(rocket|rocket_launch)/]
)
