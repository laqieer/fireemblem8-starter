#pragma once

#include "global.h"
#include "bmtrap.h"
#include "bmunit.h"
#include "chapterdata.h"
#include "eventinfo.h"
#include "eventcall.h"
#include "EAstdlib.h"
#include "constants/event-flags.h"

/*
 * Starter Chapter (Prologue) event-list manifest.
 * Victory condition: Defeat Boss (CHARACTER_ONEILL sets EVFLAG_DEFEAT_BOSS).
 * Defeat condition: Game Over if Lord (CHARACTER_EIRIKA) falls.
 */

CONST_DATA EventListScr EventListScr_Prologue_Turn[] = {
    END_MAIN
};

CONST_DATA EventListScr EventListScr_Prologue_Character[] = {
    END_MAIN
};

CONST_DATA EventListScr EventListScr_Prologue_Location[] = {
    END_MAIN
};

CONST_DATA EventListScr EventListScr_Prologue_Misc[] = {
    DefeatBoss(EventScr_Prologue_EndingScene)
    CauseGameOverIfLordDies
    END_MAIN
};

CONST_DATA EventListScr EventListScr_Prologue_SelectUnit[] = {
    END_MAIN
};

CONST_DATA EventListScr EventListScr_Prologue_SelectDestination[] = {
    END_MAIN
};

CONST_DATA EventListScr EventListScr_Prologue_UnitMove[] = {
    END_MAIN
};

CONST_DATA EventListScr * EventListScr_Prologue_Tutorial[] = {
    NULL
};

CONST_DATA struct ChapterEventGroup PrologueEvents = {
    .turnBasedEvents               = EventListScr_Prologue_Turn,
    .characterBasedEvents          = EventListScr_Prologue_Character,
    .locationBasedEvents           = EventListScr_Prologue_Location,
    .miscBasedEvents               = EventListScr_Prologue_Misc,
    .specialEventsWhenUnitSelected = EventListScr_Prologue_SelectUnit,
    .specialEventsWhenDestSelected = EventListScr_Prologue_SelectDestination,
    .specialEventsAfterUnitMoved   = EventListScr_Prologue_UnitMove,
    .tutorialEvents                = EventListScr_Prologue_Tutorial,

    .traps            = TrapData_Event_Prologue,
    .extraTrapsInHard = TrapData_Event_PrologueHard,

    .playerUnitsInNormal = UnitDef_Event_PrologueAlly,
    .playerUnitsInHard   = UnitDef_Event_PrologueAlly,

    .playerUnitsChoice1InEncounter = NULL,
    .playerUnitsChoice2InEncounter = NULL,
    .playerUnitsChoice3InEncounter = NULL,

    .enemyUnitsChoice1InEncounter = NULL,
    .enemyUnitsChoice2InEncounter = NULL,
    .enemyUnitsChoice3InEncounter = NULL,

    .beginningSceneEvents = EventScr_Prologue_BeginningScene,
    .endingSceneEvents    = EventScr_Prologue_EndingScene,
};
