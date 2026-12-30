#pragma once

#include "global.h"
#include "muctrl.h"
#include "eventcall.h"
#include "constants/characters.h"
#include "constants/classes.h"
#include "constants/items.h"

/*
 * Starter Chapter (Prologue) unit definitions.
 * Map: graphics/map/layout/PrologueMap.mar (15x10 plains valley).
 * Replace these units, coordinates, classes, and inventories to start your game.
 */

CONST_DATA struct UnitDefinition UnitDef_Event_PrologueAlly[] = {
    {
        .charIndex = CHARACTER_EIRIKA,
        .classIndex = CLASS_EIRIKA_LORD,
        .allegiance = FACTION_ID_BLUE,
        .level = 1,
        .xPosition = 5,
        .yPosition = 5,
        .items = {
            ITEM_SWORD_RAPIER,
            ITEM_SWORD_IRON,
            ITEM_VULNERARY,
        },
    },
    {
        .charIndex = CHARACTER_SETH,
        .classIndex = CLASS_PALADIN,
        .allegiance = FACTION_ID_BLUE,
        .level = 1,
        .xPosition = 6,
        .yPosition = 5,
        .items = {
            ITEM_SWORD_STEEL,
            ITEM_LANCE_SILVER,
            ITEM_VULNERARY,
        },
    },
    {
        .charIndex = CHARACTER_FRANZ,
        .classIndex = CLASS_CAVALIER,
        .allegiance = FACTION_ID_BLUE,
        .level = 1,
        .xPosition = 4,
        .yPosition = 5,
        .items = {
            ITEM_LANCE_IRON,
            ITEM_SWORD_IRON,
            ITEM_VULNERARY,
        },
    },
    { 0 },
};

CONST_DATA struct UnitDefinition UnitDef_Event_PrologueEnemy[] = {
    {
        .charIndex = CHARACTER_ONEILL,
        .classIndex = CLASS_FIGHTER,
        .allegiance = FACTION_ID_RED,
        .level = 3,
        .xPosition = 11,
        .yPosition = 7,
        .items = {
            ITEM_AXE_IRON,
        },
        .ai = { 0x03, 0x03, 0x09, 0x20 },
    },
    {
        .charIndex = 0x80,
        .classIndex = CLASS_FIGHTER,
        .allegiance = FACTION_ID_RED,
        .level = 1,
        .xPosition = 9,
        .yPosition = 6,
        .items = {
            ITEM_AXE_IRON,
        },
        .ai = { 0x00, 0x00, 0x04, 0x00 },
    },
    {
        .charIndex = 0x82,
        .classIndex = CLASS_FIGHTER,
        .allegiance = FACTION_ID_RED,
        .level = 1,
        .xPosition = 10,
        .yPosition = 7,
        .items = {
            ITEM_AXE_IRON,
        },
        .ai = { 0x00, 0x00, 0x04, 0x00 },
    },
    { 0 },
};
