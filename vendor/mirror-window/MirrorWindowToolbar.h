// Copyright MirrorLink contributors. SPDX-License-Identifier: Apache-2.0
#pragma once
#include <SDL3/SDL.h>
struct AVFrame;
typedef const struct AVFrame *(*MLCurrentFrame)(void *screen, unsigned *orientation);
typedef bool (*MLDisplayPower)(void *screen, bool on);
void mirrorlink_toolbar_install(SDL_Window *window, void *screen, MLCurrentFrame frame, MLDisplayPower power);
bool mirrorlink_toolbar_key(SDL_Window *window, const SDL_KeyboardEvent *event);
void mirrorlink_toolbar_remove(SDL_Window *window);
