.pragma library
// Radio frequency reference for the four radio pages.
// Each entry: [label, value]. Values are frequencies in MHz unless marked.
// Sources: radioreference.com, nycfirewire.net, n2nov.net, nyrepeaters.com,
// nyc-arecs.org, navcen.uscg.gov and FAA airport data. Frequencies change:
// listen-only reference, not for navigation or emergency use.

var NYC_EMERGENCY = [
    // Aviation
    ["Aviation emergency (Guard)",     "121.500"],
    ["Military aviation emergency",    "243.000"],
    ["Search & rescue",                "123.100"],
    // Marine
    ["Marine distress (Ch 16)",        "156.800"],
    ["HF marine distress",             "2182 kHz"],
    ["HF marine distress",             "4125 kHz"],
    ["HF marine distress",             "6215 kHz"],
    ["Maritime mobile net",            "14.300"],
    // NOAA Weather Radio
    ["NOAA WX-1",                      "162.550"],
    ["NOAA WX-2",                      "162.400"],
    ["NOAA WX-3",                      "162.475"],
    ["NOAA WX-4",                      "162.425"],
    ["NOAA WX-5",                      "162.450"],
    ["NOAA WX-6",                      "162.500"],
    ["NOAA WX-7",                      "162.525"],
    // Amateur calling
    ["2m FM calling",                  "146.520"],
    ["70cm FM calling",                "446.000"],
    ["6m FM calling",                  "52.525"],
    ["10m FM calling",                 "29.600"],
    // CB / GMRS / FRS
    ["CB emergency (Ch 9)",            "27.065"],
    ["GMRS emergency (Ch 20)",         "462.675"],
    ["FRS/GMRS call (Ch 1)",           "462.5625"],
    // Beacons
    ["EPIRB distress beacon",          "406.0"],
    ["Emergency locator (ELT)",        "121.500"]
]

var NYC_REPEATERS = [
    ["145.230  Bronx",       "W2CMA 114.8"],
    ["145.290  Manhattan",   "K2HR 94.8"],
    ["146.430  Brooklyn",    "KC2RA 136.5"],
    ["146.730  Brooklyn",    "KC2RC 88.5"],
    ["147.000  Manhattan",   "WB2ZSE 136.5"],
    ["147.090  Queens",      "K2HAM 114.8"],
    ["147.240  Manhattan",   "K2NYR 94.8"],
    ["147.270  Manhattan",   "W2ABC 141.3"],
    ["440.200  Bronx",       "KB2NGU 88.5"],
    ["440.550  Manhattan",   "KC2GOW P25"],
    ["440.600  Manhattan",   "NY4Z 141.3"],
    ["441.100  Citywide",    "RACES 136.5"],
    ["441.700  Manhattan",   "K2IRT 100.0"],
    ["442.050  Manhattan",   "K2HR DMR"],
    ["444.050  Manhattan",   "N2ION 114.8"],
    ["445.075  Manhattan",   "WA2CBS 114.8"],
    ["446.825  New York",    "K2RMX 141.3"]
]

var MARINE_VHF = [
    ["Ch 01A",  "156.050  Port ops"],
    ["Ch 05A",  "156.250  Port ops"],
    ["Ch 06",   "156.300  Safety"],
    ["Ch 09",   "156.450  Calling"],
    ["Ch 10",   "156.500  Commercial"],
    ["Ch 11",   "156.550  VTS call"],
    ["Ch 12",   "156.600  VTS Raritan"],
    ["Ch 13",   "156.650  Bridge"],
    ["Ch 14",   "156.700  VTS NY Harbor"],
    ["Ch 16",   "156.800  Distress"],
    ["Ch 17",   "156.850  Gov use"],
    ["Ch 18A",  "156.900  Commercial"],
    ["Ch 19A",  "156.950  SI Ferry"],
    ["Ch 20A",  "157.000  Port ops"],
    ["Ch 22A",  "157.100  USCG"],
    ["Ch 68",   "156.425  Working"],
    ["Ch 69",   "156.475  Working"],
    ["Ch 70",   "156.525  DSC"],
    ["Ch 71",   "156.575  Working"],
    ["Ch 72",   "156.625  Ship-ship"],
    ["Ch 77",   "156.875  Port ops"]
]

var AIRBAND = [
    ["Emergency (Guard)",  "121.500"],
    ["JFK Tower",          "119.100"],
    ["JFK Tower",          "123.900"],
    ["JFK Ground",         "121.650"],
    ["JFK Ground",         "121.900"],
    ["JFK Clearance",      "135.050"],
    ["JFK ATIS",           "128.725"],
    ["LGA Tower",          "118.700"],
    ["LGA Ground",         "121.700"],
    ["LGA Ground",         "121.850"],
    ["LGA Clearance",      "121.875"],
    ["LGA Clearance",      "135.200"],
    ["LGA ATIS",           "125.950"],
    ["LGA ATIS",           "127.050"],
    ["EWR Tower",          "118.300"],
    ["EWR Tower",          "134.050"],
    ["EWR Ground",         "121.800"],
    ["EWR Clearance",      "118.850"],
    ["EWR ATIS",           "134.825"],
    ["NY Approach",        "127.300"],
    ["NY Departure",       "135.900"],
    ["NYPD Aviation",      "123.100"],
    ["USCG Helicopter",    "122.900"]
]
