#pragma once

#include "global.h"
#include "bmunit.h"
#include "event.h"
#include "eventinfo.h"
#include "eventcall.h"
#include "EAstdlib.h"
#include "constants/characters.h"
#include "constants/msg.h"
#include "constants/songs.h"

/*
 * Starter Chapter (Prologue) event scripts.
 *
 * BeginningScene spawns the starter player squad and enemies, then shows a
 * brief opening prompt. Defeating the boss (CHARACTER_ONEILL) triggers
 * EndingScene, which displays the victory message and returns cleanly to the
 * title screen via MNTS. Replace MNTS with MNC2(CHAPTER_L_1) once you add
 * your next chapter.
 */

CONST_DATA EventListScr EventScr_Prologue_BeginningScene[] = {
    LOAD1(1, UnitDef_Event_PrologueAlly)
    ENUN
    LOAD1(1, UnitDef_Event_PrologueEnemy)
    ENUN
    FADU(16)
    CUMO_CHAR(CHARACTER_EIRIKA)
    STAL(30)
    CURE
    TEXTSTART
    TEXTSHOW(MSG_STARTER_OPENING)
    TEXTEND
    REMA
    NoFade
    ENDA
};

CONST_DATA EventListScr EventScr_Prologue_EndingScene[] = {
    MUSC(SONG_VICTORY)
    TEXTSTART
    TEXTSHOW(MSG_STARTER_VICTORY)
    TEXTEND
    REMA
    FADI(16)
    MNTS(0)
    ENDA
};
