# Bharat Drive — Android 0.4 Alpha
An offline driving game for Android. Fictional Delhi NCR-inspired 1 km radius world (3.14 km²), procedural 1K materials, no backend or paid dependencies.

## Features
Ten selectable vehicles: sports car (300 km/h), compact, sedan, SUV, bus, cargo truck, auto-rickshaw, pickup, van and motorcycle. Individual top speeds, models and collision sizes. Optional drag-steering wheel or arrows, handbrake, simulated body roll, six-speed manual/automatic transmissions, twelve paint finishes (auto-rickshaw uses its classic livery), four cameras, horn and headlights. Main menu, garage, 50 checkpoint, stop-and-deliver and timed-bonus route jobs with active mission resume, rewards, local cash, preferences and career saves, distance and best-speed records, fuel consumption, collision damage and roadside service, continuous 5.3 km perimeter road, additional streetscape detail, player-aware traffic braking, five environment presets (day, sunset, night, rain and fog), minimap and full-screen map, three graphics presets and 30/60 FPS cap.

This is a procedural alpha: traffic uses scripted routes, missions are checkpoint challenges (not a full transport economy), vehicle handling is simplified, weather visuals are approximate, cockpit is a stylized HUD, map not 1:1 Delhi. No on-device FPS or visual validation yet.

## Install
After CI passes, download BharatDrive-Android-v0.4 from GitHub Actions, extract APK and install. Debug signing changes may require uninstalling v0.2 first (which clears app data). Keep Play Protect enabled. Local build: python3 tools/textures.py then Godot 4.4.1 with matching Android templates and Java 17. CI runs asset import, headless startup, 300 km/h transmission tests, career/vehicle tests, actual integrated scene checks and APK signature checks. An optional software-rendered desktop preview is uploaded if the runner supports it.

## Free Mode
Separate sandbox profile and vehicle position, no currency restrictions, no career changes. Defaults to unlimited fuel and condition; optionally enable consumption and damage (repair and refuel remain free). Select traffic density, vehicle collisions with traffic, steering response, voluntary speed limiter, sound level, weather, starting location and photo view. Terrain/building collisions remain enabled. All existing vehicles and finishes are free. Career keeps its own progress and restrictions.

Added a procedural motorcycle with simplified arcade lean, a pickup and a passenger van; all retain model-specific speed limits up to 300 km/h. Career now has 50 jobs; original 20 routes are retained for existing saves.

New city additions: driving academy with parking/slalom markings, bus shelters, cycling traffic signals and mixed scripted traffic (up to 36 vehicles, with following and central-junction stops), orbit photo view and live 3D garage preview. No realistic pedestrian system or full traffic routing.

Free Mode also supports custom map destinations snapped to roads, an optional repeating day/sunset/night cycle, a seventh starting point at the driving academy, and a separate saved destination. Expanded CI exercises the sandbox garage, photo view and map destination and produces four desktop preview PNGs.

## Real NCR (0.5 development)
OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright . Derived atlas.json is supplied in the Real-NCR-open-data CI artifact. Road graph covers major roads in a bounded South Delhi–Gurugram corridor, local roads and approximate building masses near Malviya Nagar and New Colony. No Google imagery. Not 95% validated, not exact elevations or facades. Optional asphalt_02 CC0 texture by Rob Tuytel / Poly Haven. Real-map mode is separate from saved sandbox/career. If data fetch fails, the app explicitly reports unavailable rather than fabricating a map.

Real NCR has a simplified search/garage/menu interface and freely selectable existing fictional vehicles. No actual branded models have been licensed or included. Navigation respects basic one-way tags but not complex turn restrictions or live traffic; geometry is flat and not a real driving guide. Selected road material is 4K if download succeeds, not guaranteed 4K display.

Primary offline data source: BBBike NewDelhi regional PBF (https://download.bbbike.org/osm/bbbike/NewDelhi/), clipped to the stated corridor. Full mapped vehicle-accessible road classes within that corridor; detailed building masses near both endpoint neighborhoods. The largest connected road component is used for route snapping.

24 original drivable vehicle designs: 14 additional silhouettes spanning city hatchbacks, crossovers, MPVs, off-roaders, electric sedans, luxury limousines, grand tourers, track and supercars. All fictional names, no claimed licensed manufacturer likenesses. Maximum programmed speed remains 300 km/h.

Map polish: larger building coverage where PBF includes mapped footprints; oriented approximation of buildings, roof details, additional sidewalk/vegetation decoration (not surveyed), actual route overview. 4K optional concrete and asphalt photo materials. No claim of exact streetscape, elevation or 4K device rendering.

4K photo material acquisition now recognizes the official API's alternative diffuse field names and checks JPEG dimensions before including assets. If no verified photo texture is available, the build uses 1K procedural materials and must not be described as 4K.

## v0.6 realism sprint
True OSM building outline extrusion rather than oriented boxes, metre-scale world-projected surfaces, PBR normal/roughness maps where fetched, optional Poly Haven photographic pure-sky HDRI and detailed CC0 tree/lamp glTF assets. Dense near-area architectural details, geometry batching, bounded tile window, improved camera, vehicle normals and paint, and persistent garage viewport. Assets are optional and logged; fallback geometry is not photorealistic. Building heights, facade details, road furniture and vegetation positions are approximate and not surveyed. No GTA assets or claimed photorealistic replica. Android performance and visual accuracy remain unverified. CC0 sources: https://polyhaven.com/license .

Detailed imported CarConcept (if acquired): Eric Chadwick / Darmstadt Graphics Group GmbH, © 2024, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ . Source https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept . Adapted scale, paint and orientation. Khronos logo and 3D Commerce logo subject to Khronos trademark policy; no endorsement implied. Only one sports-car model is replaced by this licensed asset; other models remain original. Wheel pivots depend on imported hierarchy; fallback wheel animation is intentionally omitted rather than rotating the entire vehicle.

Mobile-friendly CC0 tevy glTF models (https://tevy.dev/models): strangler fig LOD1, street lamp LOD0, housing facade shop and food cart. Decorative props are approximate, not location-specific scans. Replaced over-budget tree and unavailable lamp downloads. Corrected unsupported environment enum.

CI now explicitly instantiates the real-world scene, asserts footprint mesh generation, tests route selection and records imported model availability. Previous smoke tests did not directly instantiate Real NCR.

Build step decodes meshopt and dequantizes optional tevy assets with glTF Transform before Godot import. Conversion failures explicitly remove the affected prop and leave a documented fallback.

## City realism v0.7
OSM mapped parks, water, parking areas and tree points (where data exists), varied CC0 wall materials, populated road spawn near the real Malviya Nagar destination, local graph-following traffic up to 24 cars, start-at-place search, auto reroute, day/sunset/night/rain appearance, four cameras, and corrected concept-car material overrides. No actual facade photographs or exact photogrammetric city reconstruction; illustrative street props, approximate weather and simple AI. Existing 50 career jobs, 24 vehicles and independent Free Mode preserved. Compatibility renderer remains default for broad Android compatibility; no GTA-quality claim.

Street detail pass: source road names displayed on generated signboards, lane count used for road markings where tagged, approximate shop awnings, air-conditioning units, warm night windows, weather-linked appearance, rain overlay and orbit photo mode. These are generated artistic details, not proof of actual on-site appearance.

## Vehicle design references (reference only)
- https://www.netcarshow.com/ — public automotive styling and proportion reference.
- https://www.vehicle-referenceimages.com/ — component and interior reference photography. See https://www.vehicle-referenceimages.com/terms and pricing. Do not scrape, redistribute, bundle photographs, or acquire paid downloads under the zero-budget constraint.
- Use original meshes or individually verified redistribution-compatible 3D assets, with author, license and source attribution. Reference photographs are not game-ready 3D geometry. Manufacturer trademarks and design rights require separate consideration.

## v0.8 driving-game interface
Original UI inspired by the control simplicity of Dr. Driving (SUD Inc.), not copied artwork or branding. Real NCR has a touch-rotation wheel, separate textured pedals, circular speedometer, compact map, small action controls, and optional arrow steering. Home presents the 3D vehicle with play/free/career/garage actions; garage uses previous/next selection and colour swatches. Existing modes remain. Legacy fictional-city HUD receives matching wheel and pedal styling. Android touch and visuals require device validation.

Interface polish: original vector action icons, distinct pause screen, persistent Real NCR control preferences (steering wheel/arrows, mirrored pedal and steering layout, three steering sensitivities), two-column settings and automated mirrored-input/pause checks. No real device test yet.

## v0.9 cockpit and controls
Generic cockpit instrument fascia with RPM and trip distance, a low-resolution live rear-view camera sharing the 3D world (disabled outside cockpit or on pause), optional mirror preference, indicator and hazard lamps, brake lights, parking brake and momentary handbrake. Car lighting is approximate, not an exact manufacturer interior. The existing three modes, road routing, vehicles and missions are retained. Automated checks cover parking brake, lamp state and mirror lifecycle; physical Android performance and actual visual accuracy require testing.

Real NCR now uses an explicit automatic D/R selector (only change direction at rest); holding the brake cannot automatically engage reverse. Legacy career and sandbox retain their original automatic driving behaviour. A separate local profile saves selected car, colour, position, active route, camera, trip distance, weather, traffic and graphics. CI tests and preview renders use separate data directories.

## v0.10 graphics-first foundation
Detailed building facades follow actual OSM polygon edges, with individually placed window frames, mullions, ledges, doors, awnings, parapets, balcony railings and air conditioners; architectural appearances remain procedural. Added road junction patches, interrupted sidewalks at junctions, bounded real-time night streetlights, traffic following behaviour and larger Ultra tile radius. Existing Compatibility APK remains available. CI additionally attempts an experimental Forward+ Vulkan package with a different app ID, enabling SSAO/SSIL/SSR at higher quality where supported. Experimental renderer is not device-tested, may be slow or unsupported, and does not establish GTA V quality. Visual improvements must be judged by genuine renders and device performance.

Visual QA follow-up: the v0.9 actual cockpit screenshot exposed severe imported-shell clipping. v0.10 hides that shell in cockpit view and uses a clear generic instrument fascia. Real-map starting and recovery positions now align to a nearby road segment, with approximate left-lane offset and one-way orientation. This is still a simulation, not surveyed lane placement.

## v0.11 Urban detail and performance
World façade shader uses real footprint edge UVs, repeatable photographic surface texture, procedural window bays, trim and nighttime illumination. Near buildings retain physical trim with a smaller detail radius. Tile-level concave footprint collision replaces oriented box collision for valid mapped outlines. Elevated rail viaducts are based on explicitly bridge/elevated-tagged OSM tracks; heights, supports and entrance canopies are illustrative, non-drivable. Underground tracks are excluded. No actual surveyed architecture or photogrammetry. Primary APK export precedes optional software-rendered previews; preview generation now checks image presence and shader errors. A shader compile on a real graphics device and mobile performance still need validation.

## v0.12 Fleet and city variation
Three detailed original concept models replace Apex GT, Trail 4x4 and Aero Coupe at the same catalog indices; source: Collect Cars by drcollect, CC BY 4.0, https://github.com/drcollect/collect-cars and https://creativecommons.org/licenses/by/4.0/. Changes: scale, orientation, paint. Imported wheel pivots are not yet verified and wheels remain static. CI requires all three imported meshes, not a procedural fallback. Unknown building heights are now varied using footprint size and building type; tagged heights/levels take precedence. Landscaping is generated within mapped parks. These are illustrative approximations rather than exact locations. Stable v0.11 remains available.

## v0.13 Streetscape experiment
Weather-specific procedural sky shader (clouds, haze and sun), plus tagged OpenStreetMap street crossings and traffic signal nodes. Rendered poles and markings are approximate and are not a recreation of specific hardware; signals currently decorative and not connected to AI. No photorealistic claim. Preserves v0.12 branch and v0.11 stable release.

Verified source GLB metadata identifies individual FL/FR/RL/RR tyre and wheel-part transforms. v0.13 adds four axle-centered wheel groups for each of the three Collect Cars models, preserving original mesh transforms, retaining brake parts on the steering carrier, rotating wheels by model radius and applying front-wheel steering. CI asserts four actual wheel pivots and rotation/steering response on every imported vehicle. The Khronos concept-car animation is unchanged.

## v0.14 District visual variation
Seven architectural shader profiles, including separate glass office, retail and industrial surfaces selected from mapped tags where present. Restored placement of existing openly licensed shopfront assets along selected nearby road-facing footprint edges. Unknown building uses are artistic estimates, not claims about real businesses. Initial spawn prefers denser mapped streets near Malviya Nagar instead of a wide but sparse road; one-way restrictions are respected. No real-city photogrammetry yet.

## v0.15 Street life
Original low-poly articulated pedestrian figures (32 pooled; 8–32 active by quality), bounded simulated sidewalk walking and clothing variation. Spatial clearance index checks road and building boundaries for pedestrians and new roadside greenery. Green strips, shrubs and additional trees; façade weathering uses world-space material variation. No actual pedestrian or vegetation census and no photorealistic people claim. Actual location renders include a second Gurugram capture. Existing modes and previous releases preserved.

Visual QA from Build 41: camera collision ray avoids building walls; side camera selects the less obstructed side. Startup prefers mapped wider roads when available. Detailed tree model receives a larger near-field budget; primitive tree fallback used only if the imported model is absent. Optional CC0 sparse_grass material (https://polyhaven.com/a/sparse_grass) for verges/green areas. Camera collision has a synthetic wall test; GPU and physical device verification remain necessary.

## v0.16 daily-use fleet
Executive Sedan, Luxury SUV and Hot Hatchback by vinish.dev (CC BY 4.0, https://vinish.dev/free-3d-models/realistic-cars), adapted for scale, paint and individual wheel motion. Existing fictional cars are retained as fallback. Imported cars are not authentic manufacturer designs. CI logs the number of successful four-wheel rigs and produces actual previews where available. No paid assets or services.

## v0.17 rendering polish
Soft procedural contact shadows beneath player and traffic cars, blended photographic soil/grass world-space material, camera-only vegetation blockers and additional cinematic candidate viewpoints. Vegetation positions and unclassified ground cover are illustrative. No added real-world terrain elevation or location-specific photographs. GPU rendering and mobile performance still need verification.

## v0.18 urban population and detail
Three detailed licensed daily-use cars also appear in bounded nearby AI traffic, with forward-biased spawning, lane offsets inferred from mapped widths, and collision spacing at spawn. Remaining traffic retains lightweight meshes. Added illustrative rooftop water tanks, utility boxes, grass tufts, facade colour variation and neutral daylight. Daily-car paint overrides preserve glass/trim/interiors; mandatory tests check wheel spin and front steering. Props and traffic are simulated, not a survey. Earlier releases preserved. No GTA V-quality or device FPS claim.

## v0.20 stability-first (from verified v0.18)
Flat-road player motion explicitly locks elevation, stops at a swept collision, and prevents traffic from entering occupied oriented vehicle rectangles. Real NCR minimap has actual vehicle heading, adaptive local zoom, cached road geometry, north-up/heading-up preference, and a full interactive pan/pinch/zoom map with recenter and fit-route controls even without a destination. Larger default pedals, gears and controls. Graphics smooth/balanced/ultra profiles use lower default render scale, shadows and traffic/vegetation budgets; Android adaptive rendering and 30/60 FPS target selection. Incremental tile loading, cached pedestrian candidates and reduced map/wheel update frequency. Not a physical device FPS guarantee. Flat road lock is deliberate; hills/bridges need an elevation system in a later version. Stable v0.18 and v0.19 are not modified.

## v0.21 mobile rendering and route clarity
Traffic has 24 low-detail proxy meshes (at most six material surfaces per vehicle) and a capped near-detail budget (0/2/4 by quality), with periodic distance-based selection. Route suffix caching avoids recalculating full route length each HUD frame; navigation provides upcoming geometry-derived turn hints and zooms near significant turns. Integrates v0.19's six daily-use cars and tevy CC0 architectural modules, with lower near-field placement caps than v0.19 and no authored modules in Smooth mode. Settings display FPS, live scale and renderer counters; genuine local and overview map captures added to CI. Additional assets are subject to existing attribution and licenses. Real Android benchmark remains required.

## v0.22 source-aware streets and performance diagnostics
OSM road surface and sidewalk tags are retained; concrete, unpaved and asphalt materials selected from actual tags where available, with inferred defaults for untagged roads. Named building signs and approximate source-tagged colours; roof shape metadata retained for later geometry work, not rendered as surveyed roof reconstruction. Added a 15-second in-game frame-time diagnostic with average FPS, 95th percentile frame time, slow-frame count and a local JSON report; no external telemetry. Standard GL APK remains primary; optional separate Mobile Vulkan renderer APK replaces the Forward+ experiment for this version, intended to evaluate Android performance rather than promise a speedup. CI tests metadata mapping and frame statistic calculations. PBF fallback initializes optional collections correctly. No paid services.

## v0.24 handling and performance reliability
Collision recovery rejects abnormal displacement and nonfinite coordinates; repeated impacts have a short damage cooldown. Tests reverse away after a collision. AI traffic movement is bounded by speed and elapsed time across graph corners, with smoothly blended steering and retained distance across edges. Frame benchmark measures real wall-clock frame intervals instead of capped engine delta; adaptive quality also reduces pedestrian density. Android rear-view mirror refresh is capped at roughly 15 Hz. Previous release remains untouched; physical device verification remains required.

## v0.25 predictive streaming and map optimisation
Prefetches one cardinal tile strip up to 105 m ahead of travel; no speculative diagonal strip, one chunk per interval, and bounded loaded neighbourhood. Minimap skips stationary redraws; expanded map correctly clips road segments that cross the viewport with both endpoints outside. Frame reports distinguish new stream operations during measurement. Desktop preview uses dummy audio to avoid absent ALSA device warnings. Peak stream time remains lifetime diagnostic; actual Android speed improvement unverified.

## v0.26 terrain efficiency and mapped roofs
Land polygons use up to three material batches per tile rather than one mesh per polygon. Source-tagged gabled, hipped and pyramidal roofs are rendered on compatible near-rectangular footprints, with approximate roof heights and fallback flat roofs for unsupported geometry. Rooftop fixtures remain procedural and their radius is quality-bounded. Façade shader reuses a texture sample and varies window pattern. Prefetched strip remains resident when stopping in the same tile. No location-specific photographic reconstruction or mobile FPS guarantee.

## v0.27 Street-front detail
Original market-inspired shutter bays, metal slats, blank shop boards and entrance steps on selected road-facing buildings, checked for street clearance and capped per tile; off in Smooth quality. Facade shader adds painted plinths and occasional brick joints without extra texture samples. Road and junction batches are combined by material (up to three fewer draw groups per tile). Generic frontages are not actual businesses or surveyed architecture. Device FPS remains unverified.
