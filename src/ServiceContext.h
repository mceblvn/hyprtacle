/*
 * SPDX-FileCopyrightText: 2026 hyprtacle contributors
 *
 * SPDX-License-Identifier: BSD-3-Clause
 */

#pragma once

#include <QString>

struct ServiceContext {
    struct Grim {
        QString executable;
        bool supportsToplevelCapture = false;
    };

    struct Options {
        bool manualCursorHide = false;
        int manualCursorHideDelayMs = 400;
    };

    Grim grim;
    Options options;
};
