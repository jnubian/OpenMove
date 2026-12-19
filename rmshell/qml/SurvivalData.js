.pragma library
// Offline survival reference. Text uses only <b> and <i> tags, "\n" line breaks, bullets "• ".
var TOPICS = [
  { name: "Water", sub: "Finding, collecting and making water safe",
    text: "<b>Priorities.</b> Most people last about 3 days without water, so water comes before food. Drink small amounts often rather than large amounts at once.\n\n" +
      "<b>Finding water</b>\n" +
      "• Follow animal trails. Birds and insects heading in one direction at dusk often lead to water.\n" +
      "• In a dry streambed, dig in the low point on the outside of a bend; water may seep up.\n" +
      "• Lush green lines in dry land usually mark groundwater.\n" +
      "• Running water is usually safer than standing water, but treat all of it.\n\n" +
      "<b>Collecting</b>\n" +
      "• Rain: spread a tarp or poncho so it runs into a container.\n" +
      "• Dew: tie cloth around your ankles and walk through wet grass early in the morning, then wring it out.\n" +
      "• Solar still: dig a bowl-shaped hole, put a container in its centre, cover with clear plastic weighted in the middle so it drips into the container. Yields are small.\n" +
      "• Transpiration bag: seal a clear bag around a leafy branch in sun. Use only plants you know are safe.\n" +
      "• Never drink seawater or your own urine; both make dehydration worse.\n\n" +
      "<b>Making it safe</b>\n" +
      "• Boil vigorously for 1 minute (3 minutes above about 2000 m). This kills bacteria, viruses and parasites.\n" +
      "• Without boiling, use chlorine dioxide tablets (about 4 hours, follow the label) or a filter rated for bacteria and protozoa.\n" +
      "• Clear water is not automatically safe.\n\n" +
      "<b>How much.</b> Aim for about 2 litres a day in mild weather and more when hot, working or ill. Dark yellow urine, a dry mouth and dizziness mean you need more." },

  { name: "Fire", sub: "Tinder, kindling, starting and safety",
    text: "<b>The fire triangle.</b> Fire needs fuel, heat and oxygen. Remove any one and it goes out.\n\n" +
      "<b>Three sizes of fuel</b>\n" +
      "• Tinder: dry, fluffy material that catches a spark, such as dry grass, birch bark, cattail fluff or shredded inner bark.\n" +
      "• Kindling: dry twigs about the thickness of a pencil, snapped rather than bent.\n" +
      "• Fuel: wood about the thickness of a wrist to a finger, added once the flame is strong.\n\n" +
      "<b>Building</b>\n" +
      "• Choose a clear spot away from overhanging branches, dry leaves and your tent.\n" +
      "• Build a small tepee of kindling over tinder, or a platform of dry sticks with tinder underneath.\n" +
      "• Light the tinder on the windward side. Blow gently at the base, not hard at the top.\n" +
      "• Feed in kindling, then fuel, one piece at a time, leaving air gaps.\n\n" +
      "<b>Starting without matches</b>\n" +
      "• Ferro rod: scrape the rod hard with the striker to throw sparks into tinder.\n" +
      "• Lens: a magnifying glass in strong sun focused on dark, dry tinder.\n" +
      "• Bow drill: a spindle spun in a fireboard makes a glowing coal; tip it into tinder.\n\n" +
      "<b>Safety</b>\n" +
      "• Never run a fire inside a closed tent, snow cave or shelter. Carbon monoxide kills silently.\n" +
      "• Keep the fire small. It needs less wood and is easier to control.\n" +
      "• Never leave it unattended. To put it out, drown it with water, stir the ashes, and repeat until the ashes are cool to the touch.\n" +
      "• Smoke and light at night are visible to rescuers and attract animals; keep food away." },

  { name: "Shelter", sub: "Site choice, insulation and simple builds",
    text: "<b>Priorities.</b> In cold or wet conditions, shelter matters more than fire. Stop getting wetter and colder first.\n\n" +
      "<b>Site</b>\n" +
      "• Use natural shelter: dense conifers, rock overhangs, ditches out of the wind.\n" +
      "• Stay away from dead trees and branches overhead (widowmakers).\n" +
      "• Avoid low ground in cold weather, where cold air pools, and avoid dry riverbeds and flood plains.\n" +
      "• Stay within reach of water, but not so close that the ground is soft and wet.\n\n" +
      "<b>Insulate from the ground.</b> The ground draws heat away faster than the air does. Put a thick layer of leaves, moss, pine needles or your pack under you.\n\n" +
      "<b>Debris hut.</b> Prop a ridgepole on a fork or between two trees. Lean branches along both sides, then pile leaves and debris thickly over them until it is at least 60 cm deep. Make the entrance small and face it away from the wind. A small space warms up quickly from your body heat.\n\n" +
      "<b>Lean-to.</b> Lash a ridgepole at waist height between two trees and lean sticks along one side. Cover with bark, leaves or a tarp. If you light a fire in front, use a reflector so the heat bounces in, and keep it well away from the shelter.\n\n" +
      "<b>Clothing.</b> Dress in layers. Sweat soaks clothing and then chills you, so loosen layers before you overheat. Cover your head, since a lot of heat escapes from it.\n\n" +
      "<b>Visibility.</b> Choose open ground and bright colours so rescuers can spot the shelter from the air." },

  { name: "Food", sub: "Needs, foraging, animals and storage",
    text: "<b>Priorities.</b> A person can survive around three weeks without food, but strength and judgement fall within days. Food comes after water, shelter and warmth.\n\n" +
      "<b>Energy.</b> An adult needs roughly 2000 to 2500 kcal a day at rest and in light activity, and more when working hard or cold.\n\n" +
      "<b>Foraging</b>\n" +
      "• Learn a few plants thoroughly before relying on them. See the Wild Edibles app.\n" +
      "• Never eat mushrooms unless an expert has identified them; several deadly species look like edible ones.\n" +
      "• Do not eat plants you cannot identify. Be wary of milky sap, a bitter almond smell or a soapy taste.\n\n" +
      "<b>Animals</b>\n" +
      "• Insects, snails and worms are protein-rich when cooked. Avoid brightly coloured insects and hairy caterpillars.\n" +
      "• Fishing with a simple hook or a trap in shallow water is often the easiest source.\n" +
      "• Snares and traps are illegal in many places; check local rules first.\n" +
      "• Cook meat and fish thoroughly. Do not eat animals that died without you killing them, or that look sick.\n\n" +
      "<b>Storage.</b> Dry meat or fish over smoke, and keep food sealed and away from your sleeping area. In bear country, hang food from a tree well away from camp." },

  { name: "Signalling", sub: "Emergency numbers, ground signs and mirror",
    text: "<b>Universal distress signal.</b> Three of anything: three fires in a triangle, three whistle blasts, three gunshots, three flashes of light. Repeat at intervals.\n\n" +
      "<b>Emergency number.</b> In Europe call 112. It works on any mobile network and often without a SIM card. Calls may fail in the wild, but text messages sometimes get through. Some countries accept SMS to 112; check locally.\n\n" +
      "<b>Morse SOS</b> is three dots, three dashes, three dots. See the Morse Code app.\n\n" +
      "<b>Mirror signal.</b> Hold the mirror near your face and look through the sighting hole or the centre of the mirror at the target. Use your other hand to aim the flash at the target. Flash in steady sequences; aircraft can see flashes many kilometres away.\n\n" +
      "<b>Ground-to-air codes</b> (lay out large symbols in contrasting material):\n" +
      "• V: need assistance\n" +
      "• X: need medical assistance\n" +
      "• F: need food and water\n" +
      "• LL: unable to proceed\n" +
      "• Y: yes    N: no\n" +
      "• Arrow: proceeding in this direction\n\n" +
      "<b>Be visible.</b> Use bright colours, large shapes and open ground. A whistle carries much further than your voice. A personal locator beacon (PLB) sends your position by satellite; check the battery and register it." },

  { name: "Navigation", sub: "Staying found, the sun, the stars and shadows",
    text: "<b>If you are lost</b>\n" +
      "• STOP: stop moving, think, observe, plan.\n" +
      "• If someone knows your route and expects you back, stay put. Moving usually makes search harder.\n" +
      "• Note the time, your last known position and the direction you came from.\n\n" +
      "<b>Handrails.</b> Follow linear features: rivers, roads, ridgelines, fence lines.\n" +
      "<b>Aim off.</b> If you need to reach a river, aim to one side of it so you know which way to turn when you arrive.\n\n" +
      "<b>Watch method (Northern Hemisphere).</b> Point the hour hand at the sun. South is halfway between the hour hand and the 12. In daylight saving time, use the 1 o'clock mark instead of the hour hand.\n\n" +
      "<b>Watch method (Southern Hemisphere).</b> Point the 12 at the sun. North is halfway between the 12 and the hour hand.\n\n" +
      "<b>Shadow stick.</b> Push a straight stick upright into flat ground. Mark the tip of its shadow, wait 10 to 15 minutes, and mark again. The first mark is west and the second is east. Standing with the first mark at your left foot, you face north (Northern Hemisphere).\n\n" +
      "<b>Stars.</b> In the Northern Hemisphere, find the Big Dipper. Follow the line through its two outer \"pointer\" stars about five times their distance apart to reach Polaris, the North Star, which is within about 1 degree of north. In the Southern Hemisphere, extend the long axis of the Southern Cross about four and a half times to find the point near the south celestial pole." },

  { name: "Weather signs", sub: "Reading clouds, wind, pressure and storms",
    text: "<b>Clouds.</b>\n" +
      "• High, thin, wispy cirrus: fair for now; a change may follow.\n" +
      "• A halo around the sun or moon (thin cloud): moisture is arriving, rain is often within about 24 hours.\n" +
      "• Towering cumulus that grow tall in the afternoon: storms may follow.\n" +
      "• Anvil-topped cumulonimbus: thunderstorm, heavy rain, gusts and lightning.\n\n" +
      "<b>Pressure.</b> A falling barometer means worsening weather; a steady or rising one means improving or stable conditions. Watch the trend over several hours.\n\n" +
      "<b>Sky colour.</b> \"Red sky at night, shepherd's delight; red sky in the morning, shepherd's warning.\" Red in the morning often means a weather system is approaching from the west.\n\n" +
      "<b>Wind.</b> A shift to a warmer, damp, southerly or southwesterly wind often comes before rain in the Northern Hemisphere. Smoke rising straight up is fair weather; smoke drifting low or sideways suggests wind or change.\n\n" +
      "<b>Animals and dew.</b> Swallows and insects flying low often mean rain is coming. Heavy dew and clear, cold nights usually mean fair weather the next day.\n\n" +
      "<b>Thunder.</b> Count the seconds between lightning and thunder and divide by 3 for distance in kilometres. Seek shelter within a sturdy building or closed car. Stay inside for 30 minutes after the last thunder. Avoid open ground, ridges, lone trees and water." }
];
