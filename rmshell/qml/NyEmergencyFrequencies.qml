import QtQuick
import "RadioData.js" as RD
RadioList { title: root.t("Emergency Frequencies"); subtitle: root.t("NYC FIRE · EMS · POLICE"); back: "app:RadioFrequencies"; rows: RD.NYC_EMERGENCY }
