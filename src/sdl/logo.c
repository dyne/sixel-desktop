/*
 * Copyright (C) 2026-2027 Dyne.org foundation
 * Designed, written and maintained by Denis Roio <jaromil@dyne.org>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#include "logo.h"
#include "incbin.h"

#define GIF_BIGE (SDL_BYTEORDER == SDL_BIG_ENDIAN)
#include "gif_load.h"

INCBIN(DyneLogo, "dyne_org_logo_88.gif");

typedef struct {
    SDL_Texture *texture;
    Uint64 end_ms;
} logo_frame;

struct st_logo {
    SDL_Renderer *renderer;
    logo_frame *frames;
    int count;
    Uint64 start_ms;
};

typedef struct {
    st_logo *logo;
    SDL_Color pixels[ST_LOGO_SIZE][ST_LOGO_SIZE];
    bool failed;
} logo_decoder;

static void read_frame(void *context, struct GIF_WHDR *gif)
{
    logo_decoder *decoder = context;
    st_logo *logo = decoder->logo;
    if (decoder->failed) return;
    /* The embedded artwork uses full-canvas, non-interlaced frames. */
    if (gif->xdim != ST_LOGO_SIZE || gif->ydim != ST_LOGO_SIZE ||
        gif->frxd != ST_LOGO_SIZE || gif->fryd != ST_LOGO_SIZE ||
        gif->frxo || gif->fryo || gif->intr || !gif->cpal || gif->nfrm <= 0 ||
        gif->mode == GIF_PREV || gif->time <= 0) {
        SDL_SetError("Unsupported frame in the embedded Dyne.org logo");
        decoder->failed = true;
        return;
    }
    if (!logo->frames) {
        logo->frames = SDL_calloc((size_t)gif->nfrm, sizeof(*logo->frames));
        if (!logo->frames) {
            decoder->failed = true;
            return;
        }
    }
    for (int y = 0; y < ST_LOGO_SIZE; ++y) {
        for (int x = 0; x < ST_LOGO_SIZE; ++x) {
            int index = gif->bptr[y * ST_LOGO_SIZE + x];
            if (index != gif->tran && index < gif->clrs)
                decoder->pixels[y][x] = (SDL_Color){gif->cpal[index].R, gif->cpal[index].G,
                                                    gif->cpal[index].B, SDL_ALPHA_OPAQUE};
        }
    }

    Uint64 previous_end = logo->count ? logo->frames[logo->count - 1].end_ms : 0;
    logo_frame *frame = &logo->frames[logo->count++];
    frame->end_ms = previous_end + (Uint64)gif->time * 10;
    frame->texture = SDL_CreateTexture(logo->renderer, SDL_PIXELFORMAT_RGBA32,
                                       SDL_TEXTUREACCESS_STATIC, ST_LOGO_SIZE, ST_LOGO_SIZE);
    if (!frame->texture || !SDL_SetTextureBlendMode(frame->texture, SDL_BLENDMODE_BLEND) ||
        !SDL_UpdateTexture(frame->texture, NULL, decoder->pixels, sizeof(decoder->pixels[0]))) {
        decoder->failed = true;
        return;
    }
    if (gif->mode == GIF_BKGD) SDL_zero(decoder->pixels);
}

st_logo *st_logo_create(SDL_Renderer *renderer)
{
    st_logo *logo = SDL_calloc(1, sizeof(*logo));
    if (!logo) return NULL;
    logo->renderer = renderer;
    logo_decoder decoder = {.logo = logo};
    long count = GIF_Load((void *)gDyneLogoData, gDyneLogoSize, read_frame, NULL, &decoder, 0);
    if (decoder.failed || count <= 0 || count != logo->count) {
        if (!decoder.failed) SDL_SetError("Could not decode the embedded Dyne.org logo");
        st_logo_destroy(logo);
        return NULL;
    }
    logo->start_ms = SDL_GetTicks();
    return logo;
}

bool st_logo_draw(st_logo *logo, const SDL_FRect *rect, Uint64 *deadline)
{
    Uint64 now = SDL_GetTicks();
    Uint64 elapsed = (now - logo->start_ms) % logo->frames[logo->count - 1].end_ms;
    int i = 0;
    while (elapsed >= logo->frames[i].end_ms) ++i;
    *deadline = now + (logo->frames[i].end_ms - elapsed);
    return SDL_RenderTexture(logo->renderer, logo->frames[i].texture, NULL, rect);
}

void st_logo_destroy(st_logo *logo)
{
    if (!logo) return;
    for (int i = 0; i < logo->count; ++i) SDL_DestroyTexture(logo->frames[i].texture);
    SDL_free(logo->frames);
    SDL_free(logo);
}
