// nevebotoes: barra de título com fechar, minimizar e maximizar (estilo macOS).
// O desenho e o tratamento de entrada partem do hyprbars (hyprwm/hyprland-plugins, BSD-3, ver LICENSE).
#define WLR_USE_UNSTABLE

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/render/decorations/IHyprWindowDecoration.hpp>
#include <hyprland/src/render/decorations/DecorationPositioner.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/view/LayerSurface.hpp>
#include <hyprland/src/workspace/HLWorkspace.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopTimer.hpp>
#include <hyprland/src/config/ConfigValue.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/config/ConfigManager.hpp>
#include <hyprland/src/config/shared/actions/ConfigActions.hpp>
#include <hyprland/src/config/values/types/BoolValue.hpp>
#include <hyprland/src/config/values/types/ColorValue.hpp>
#include <hyprland/src/config/values/types/IntValue.hpp>
#include <hyprland/src/config/values/types/StringValue.hpp>
#include <hyprland/src/protocols/LayerShell.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprutils/os/Process.hpp>

#include <algorithm>
#include <array>
#include <cmath>
#include <numbers>
#include <chrono>
#include <format>
#include <cairo/cairo.h>

extern "C" {
#include <lua.h>
}

using namespace Render::GL;

static const char*  MINIMIZADAS = "special:minimizadas";
static const double BOTAO = 15, ESPACO = 9, MARGEM = 15;

static HANDLE       PHANDLE = nullptr;
static struct {
    SP<Config::Values::CBoolValue>   ligado;
    SP<Config::Values::CIntValue>    altura, texto;
    SP<Config::Values::CColorValue>  fundo, corTexto, inativo, fechar, minimizar, maximizar, simbolo;
    SP<Config::Values::CStringValue> fonte, menu;
} cfg;

static CHyprColor cor(const SP<Config::Values::CColorValue>& v) {
    return CHyprColor{static_cast<uint64_t>(v->value())};
}

// Cristal de seis braços desenhado aqui, na cor do botão: não depende de fonte.
// 0 com ramos (fechar), 1 com pontas redondas (minimizar), 2 com anel (maximizar).
static SP<Render::ITexture> cristal(int qual, const CHyprColor& c, int lado) {
    cairo_surface_t* tela = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, lado, lado);
    cairo_t*         cr   = cairo_create(tela);
    const double     R    = lado / 2.0 - 1.0;

    cairo_translate(cr, lado / 2.0, lado / 2.0);
    cairo_set_source_rgba(cr, c.r, c.g, c.b, c.a);
    cairo_set_line_width(cr, std::max(1.2, lado * 0.105));
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
    for (int i = 0; i < 6; ++i) {
        cairo_move_to(cr, 0, 0);
        cairo_line_to(cr, 0, -R);
        if (qual == 0) {
            cairo_move_to(cr, -R * 0.30, -R * 0.88);
            cairo_line_to(cr, 0, -R * 0.58);
            cairo_line_to(cr, R * 0.30, -R * 0.88);
        }
        cairo_stroke(cr);
        if (qual == 1) {
            cairo_arc(cr, 0, -R * 0.78, R * 0.22, 0, 2 * std::numbers::pi);
            cairo_fill(cr);
        }
        if (qual == 2) {
            cairo_move_to(cr, 0, -R * 0.56);
            cairo_line_to(cr, R * 0.56 * std::sin(std::numbers::pi / 3), -R * 0.56 * std::cos(std::numbers::pi / 3));
            cairo_stroke(cr);
        }
        cairo_rotate(cr, std::numbers::pi / 3);
    }
    cairo_surface_flush(tela);
    auto textura = g_pHyprRenderer->createTexture(tela);
    cairo_destroy(cr);
    cairo_surface_destroy(tela);
    return textura;
}

class CBarra;
static std::vector<CBarra*> barras;

class CBarra : public IHyprWindowDecoration {
  public:
    CBarra(PHLWINDOW w) : IHyprWindowDecoration(w), m_janela(w) {
        m_botao = Event::bus()->m_events.input.mouse.button.listen([this](IPointer::SButtonEvent e, Event::SCallbackInfo& info) { clique(info, e); });
        m_mover = Event::bus()->m_events.input.mouse.move.listen([this](Vector2D, Event::SCallbackInfo&) { movimento(); });
        barras.push_back(this);
    }
    ~CBarra() override {
        soltarEspera(); // o temporizador guarda um ponteiro para esta barra
        std::erase(barras, this);
    }

    SDecorationPositioningInfo getPositioningInfo() override {
        SDecorationPositioningInfo info;
        info.policy         = DECORATION_POSITION_STICKY;
        info.edges          = DECORATION_EDGE_TOP;
        info.priority       = 10005;
        info.reserved       = true;
        info.desiredExtents = {{0, altura()}, {0, 0}};
        return info;
    }
    void onPositioningReply(const SDecorationPositioningReply& r) override {
        m_caixa = r.assignedGeometry;
    }
    eDecorationType getDecorationType() override {
        return DECORATION_CUSTOM;
    }
    eDecorationLayer getDecorationLayer() override {
        return DECORATION_LAYER_UNDER;
    }
    uint64_t getDecorationFlags() override {
        return DECORATION_ALLOWS_MOUSE_INPUT | DECORATION_PART_OF_MAIN_WINDOW;
    }
    std::string getDisplayName() override {
        return "NeveBotoes";
    }
    void updateWindow(PHLWINDOW) override {
        damageEntire();
    }
    void damageEntire() override {
        g_pHyprRenderer->damageBox(caixaGlobal());
    }
    void draw(Render::CRenderContext& ctx, PHLMONITOR, const float& a, const Render::SWindowRenderPresentation&) override;
    void pintar(Render::CRenderContext& ctx, PHLMONITOR monitor, float a);

    void recarregar() {
        m_titulo = nullptr;
        for (auto& i : m_icones)
            i = nullptr;
        g_pDecorationPositioner->repositionDeco(this);
        damageEntire();
    }

    CBox caixaGlobal() {
        const auto W = m_janela.lock();
        if (!validMapped(W))
            return {};
        CBox box = m_caixa;
        box.translate(g_pDecorationPositioner->getEdgeDefinedPoint(DECORATION_EDGE_TOP, W));
        if (W->m_workspace && !(W->m_state & Desktop::View::WINDOW_STATE_PINNED))
            box.translate(W->m_workspace->m_renderOffset->value());
        return box;
    }

  private:
    PHLWINDOWREF                        m_janela;
    CBox                                m_caixa;
    SP<Render::ITexture>                m_titulo;
    std::array<SP<Render::ITexture>, 3> m_icones;
    std::string                         m_ultimoTitulo;
    float                               m_escala  = 0;
    int                                 m_largura = 0;
    bool                                m_sobre   = false; // cursor sobre os botões
    bool                                m_engoliu = false; // o aperto foi nosso, o soltar também é
    bool                                m_arrastarPendente = false, m_arrastando = false;
    int                                 m_apertado = -1;
    bool                                m_direito  = false; // aperto direito engolido
    SP<CEventLoopTimer>                 m_espera;           // segurando o verde
    std::chrono::steady_clock::time_point m_sobreDesde{};
    std::chrono::steady_clock::time_point m_ultimoClique{};
    CHyprSignalListener                 m_botao, m_mover;

    static int altura() {
        return cfg.ligado->value() ? static_cast<int>(cfg.altura->value()) : 0;
    }
    Vector2D cursor() {
        return g_pInputManager->getMouseCoordsInternal() - caixaGlobal().pos();
    }

    // 0 fechar, 1 minimizar, 2 maximizar, -1 nenhum.
    int botaoEm(const Vector2D& p) {
        const double y = (altura() - BOTAO) / 2.0;
        for (int i = 0; i < 3; ++i) {
            const double x = MARGEM + i * (BOTAO + ESPACO);
            if (p.x >= x - ESPACO / 2 && p.x < x + BOTAO + ESPACO / 2 && p.y >= y - 4 && p.y < y + BOTAO + 4)
                return i;
        }
        return -1;
    }

    bool entradaValida() {
        const auto W = m_janela.lock();
        if (!cfg.ligado->value() || !validMapped(W) || !W->wlSurface())
            return false;
        if (g_pSeatManager->m_seatGrab && !g_pSeatManager->m_seatGrab->accepts(W->wlSurface()->resource()))
            return false;

        const auto MOUSE   = g_pInputManager->getMouseCoordsInternal();
        const auto MONITOR = Desktop::focusState()->monitor();
        if (!MONITOR)
            return false;

        Desktop::CViewHitTester hit{*Desktop::viewState()};
        const auto              EMBAIXO = hit.windowAt(MOUSE, Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS | Desktop::View::ALLOW_FLOATING);
        if (EMBAIXO != W)
            return false;

        // Menus e painéis do shell ficam por cima: o clique é deles.
        PHLLS    camada = nullptr;
        Vector2D local;
        for (const auto NIVEL : {ZWLR_LAYER_SHELL_V1_LAYER_TOP, ZWLR_LAYER_SHELL_V1_LAYER_OVERLAY}) {
            hit.layerSurfaceAt(MOUSE, &MONITOR->m_layerSurfaceLayers[NIVEL], &local, &camada);
            if (camada)
                return false;
        }
        return true;
    }

    void movimento() {
        if (!validMapped(m_janela.lock()))
            return;
        const bool SOBRE = cfg.ligado->value() && botaoEm(cursor()) >= 0;
        if (SOBRE != m_sobre) {
            m_sobre      = SOBRE;
            m_sobreDesde = std::chrono::steady_clock::now();
            damageEntire();
        }
        if (m_espera && botaoEm(cursor()) != 2)
            soltarEspera();
        if (m_arrastarPendente) {
            m_arrastarPendente = false;
            m_arrastando       = true;
            g_layoutManager->beginDragTarget(m_janela.lock()->layoutTarget(), MBIND_MOVE);
        }
    }

    // Comando que abre o menu de encaixe; vazio desliga o gesto.
    static bool temMenu() {
        return !std::string{cfg.menu->value()}.empty();
    }
    void pedirMenu() {
        g_pEventLoopManager->doLater([ref = m_janela] {
            const auto W = ref.lock();
            if (!validMapped(W))
                return;
            // O comando recebe em $1 o endereço, no formato do hyprctl.
            Hyprutils::OS::CProcess processo("/bin/sh", {"-c", std::string{cfg.menu->value()}, "sh", std::format("0x{:x}", reinterpret_cast<uintptr_t>(W.get()))});
            processo.runAsync();
        });
    }
    void esperarVerde() {
        soltarEspera();
        m_espera = makeShared<CEventLoopTimer>(
            std::chrono::milliseconds(400),
            [this](SP<CEventLoopTimer>, void*) {
                if (m_apertado != 2 || !validMapped(m_janela.lock()) || botaoEm(cursor()) != 2)
                    return;
                m_apertado = -1; // soltar depois não maximiza
                pedirMenu();
            },
            nullptr);
        g_pEventLoopManager->addTimer(m_espera);
    }
    void soltarEspera() {
        if (!m_espera)
            return;
        m_espera->cancel();
        g_pEventLoopManager->removeTimer(m_espera);
        m_espera.reset();
    }

    void clique(Event::SCallbackInfo& info, const IPointer::SButtonEvent& e) {
        if (e.state != WL_POINTER_BUTTON_STATE_PRESSED) {
            soltar(info, e.button);
            return;
        }
        const bool DIREITO = e.button == 0x111; /* BTN_RIGHT */
        if ((e.button != 0x110 /* BTN_LEFT */ && !DIREITO) || !entradaValida())
            return;

        const auto W = m_janela.lock();
        const auto P = cursor();
        if (P.x < 0 || P.y < 0 || P.x >= caixaGlobal().w || P.y >= altura() || W->hasPopupAt(P + caixaGlobal().pos()))
            return;
        // O botão direito só vale no verde; no resto da barra segue como antes.
        if (DIREITO && (botaoEm(P) != 2 || !temMenu()))
            return;

        if (Desktop::focusState()->window() != W)
            Desktop::focusState()->fullWindowFocus(W, Desktop::FOCUS_REASON_CLICK);
        if (W->isFloating())
            Desktop::windowState()->raise(W);

        info.cancelled = true;
        if (DIREITO) {
            m_direito = true;
            pedirMenu();
            return;
        }
        m_engoliu  = true;
        m_apertado = botaoEm(P);
        if (m_apertado == 2 && temMenu())
            esperarVerde();
        if (m_apertado >= 0)
            return;

        const auto AGORA = std::chrono::steady_clock::now();
        if (AGORA - m_ultimoClique < std::chrono::milliseconds(400))
            agir(2); // duplo clique na barra maximiza, como no macOS
        else
            m_arrastarPendente = true;
        m_ultimoClique = AGORA;
    }

    void soltar(Event::SCallbackInfo& info, uint32_t botao) {
        if (botao == 0x111) {
            if (m_direito)
                info.cancelled = true;
            m_direito = false;
            return;
        }
        if (botao != 0x110 || !m_engoliu)
            return;
        soltarEspera();
        info.cancelled     = true;
        m_engoliu          = false;
        m_arrastarPendente = false;
        if (m_arrastando) {
            m_arrastando = false;
            g_layoutManager->endDragTarget();
        }
        // Como no macOS: só vale se soltar em cima do mesmo botão.
        if (m_apertado >= 0 && validMapped(m_janela.lock()) && botaoEm(cursor()) == m_apertado)
            agir(m_apertado);
        m_apertado = -1;
    }

    // A ação fica para depois do evento: fechar a janela destrói esta barra.
    void agir(int qual) {
        g_pEventLoopManager->doLater([ref = m_janela, qual] {
            const auto W = ref.lock();
            if (!validMapped(W))
                return;
            if (qual == 0)
                (void)Config::Actions::closeWindow(W);
            else if (qual == 1) {
                if (W->m_workspace && W->m_workspace->addressableName() == MINIMIZADAS) {
                    const auto MONITOR = Desktop::focusState()->monitor();
                    if (MONITOR && MONITOR->m_activeWorkspace)
                        (void)Config::Actions::moveToWorkspace(MONITOR->m_activeWorkspace, false, W);
                } else
                    (void)Config::Actions::moveToWorkspace(std::string{MINIMIZADAS}, true, W);
            } else {
                const bool CHEIA = Fullscreen::controller()->isFullscreen(W);
                Fullscreen::controller()->setFullscreenMode(W, CHEIA ? Fullscreen::FSMODE_NONE : Fullscreen::FSMODE_MAXIMIZED);
            }
        });
    }
};

class CPasse : public IPassElement {
  public:
    CPasse(CBarra* b, float a) : m_barra(b), m_a(a) {}
    std::vector<UP<IPassElement>> draw(Render::CRenderContext& ctx) override {
        m_barra->pintar(ctx, ctx.m_data.pMonitor.lock(), m_a);
        return {};
    }
    bool needsLiveBlur(Render::CRenderContext&) override {
        return cor(cfg.fundo).a * m_a < 1.F;
    }
    bool needsPrecomputeBlur(Render::CRenderContext&) override {
        return false;
    }
    std::optional<CBox> boundingBox(Render::CRenderContext& ctx) override {
        return m_barra->caixaGlobal().translate(-ctx.m_data.pMonitor->m_position).expand(10);
    }
    const char* passName() override {
        return "CNevePasse";
    }
    ePassElementType type() override {
        return EK_CUSTOM;
    }

  private:
    CBarra* m_barra;
    float   m_a;
};

void CBarra::draw(Render::CRenderContext& ctx, PHLMONITOR, const float& a, const Render::SWindowRenderPresentation&) {
    const auto W = m_janela.lock();
    if (!cfg.ligado->value() || !validMapped(W) || !W->m_ruleApplicator->decorate().valueOrDefault())
        return;
    Render::IHyprRenderer::addPassElement(ctx, makeUnique<CPasse>(this, a));
}

void CBarra::pintar(Render::CRenderContext& ctx, PHLMONITOR monitor, float a) {
    const auto W = m_janela.lock();
    if (!validMapped(W) || !monitor || altura() < 1)
        return;

    const float  S     = monitor->m_scale;
    const auto   DECO  = caixaGlobal();
    const double RAIO  = W->presentation().rounding();
    const int    RAIOS = RAIO > 0 ? static_cast<int>(RAIO * S) : 0;

    CBox barra = {DECO.x - monitor->m_position.x, DECO.y - monitor->m_position.y, DECO.w, DECO.h + RAIO * 3};
    barra.translate(W->presentation().floatingOffset()).scale(S).round();
    if (barra.w < 1 || barra.h < 1)
        return;

    g_pHyprOpenGL->scissor(ctx, barra);

    // Recorta a área da janela para os cantos arredondados encaixarem.
    if (RAIOS) {
        const auto POS = W->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
        const auto TAM = W->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT);
        CBox       jan = {POS.x + W->presentation().floatingOffset().x - monitor->m_position.x + 1, POS.y + W->presentation().floatingOffset().y - monitor->m_position.y + 1,
                          TAM.x - 2, TAM.y - 2};
        if (W->m_workspace && !(W->m_state & Desktop::View::WINDOW_STATE_PINNED))
            jan.translate(W->m_workspace->m_renderOffset->value());
        jan.scale(S).round();

        glStencilMask(0xFF);
        glClearStencil(0);
        glClear(GL_STENCIL_BUFFER_BIT);
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, true);
        glStencilFunc(GL_ALWAYS, 1, -1);
        glStencilOp(GL_KEEP, GL_KEEP, GL_REPLACE);
        glColorMask(GL_FALSE, GL_FALSE, GL_FALSE, GL_FALSE);
        g_pHyprOpenGL->renderRect(ctx, jan, CHyprColor(0, 0, 0, 0), {.round = RAIOS, .roundingPower = W->presentation().roundingPower()});
        glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
        glStencilFunc(GL_NOTEQUAL, 1, -1);
    }

    auto fundo = cor(cfg.fundo);
    fundo.a *= a;
    // O mesmo vidro do conteúdo, para a emenda entre barra e janela não aparecer.
    g_pHyprOpenGL->renderRect(ctx, barra, fundo, {.round = RAIOS, .roundingPower = W->presentation().roundingPower(), .blur = fundo.a < 1.F, .blurA = a});

    if (RAIOS) {
        glClearStencil(0);
        glClear(GL_STENCIL_BUFFER_BIT);
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, false);
        glStencilMask(-1);
        glStencilFunc(GL_ALWAYS, 1, 0xFF);
    }

    const CBox AREA    = {barra.x, barra.y, DECO.w * S, DECO.h * S};
    const bool FOCADA  = Desktop::focusState()->window() == W;
    const auto FONTE   = cfg.fonte->value();
    const int  RESERVA = static_cast<int>((MARGEM + 3 * (BOTAO + ESPACO)) * S);
    const int  MAXIMO  = static_cast<int>(AREA.w) - 2 * RESERVA;
    const auto TITULO  = W->metadata().title();

    if (!m_titulo || m_ultimoTitulo != TITULO || m_escala != S || m_largura != MAXIMO) {
        if (m_escala != S)
            for (auto& i : m_icones)
                i = nullptr;
        m_ultimoTitulo = TITULO;
        m_escala       = S;
        m_largura      = MAXIMO;
        m_titulo       = nullptr;
        if (!TITULO.empty() && MAXIMO > 0)
            m_titulo = g_pHyprRenderer->renderText(TITULO, cor(cfg.corTexto), std::round(cfg.texto->value() * S), false, FONTE, MAXIMO, 500);
    }

    if (m_titulo) {
        CBox t = {AREA.x + (AREA.w - m_titulo->m_size.x) / 2.0, AREA.y + (AREA.h - m_titulo->m_size.y) / 2.0, m_titulo->m_size.x, m_titulo->m_size.y};
        t.round();
        g_pHyprOpenGL->renderTexture(ctx, m_titulo, t, {.a = FOCADA ? a : a * 0.55F});
    }

    const std::array<CHyprColor, 3>  CORES   = {cor(cfg.fechar), cor(cfg.minimizar), cor(cfg.maximizar)};
    // Com o cursor em cima, cada círculo vira um cristal, com um giro curto.
    static CConfigValue<Config::INTEGER> ANIMA("animations:enabled");
    const double PASSADO = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - m_sobreDesde).count();
    const double FEITO   = *ANIMA ? std::min(PASSADO / 220.0, 1.0) : 1.0;
    const double GIRO    = -std::pow(1.0 - FEITO, 3) * std::numbers::pi / 3.0;
    for (int i = 0; i < 3; ++i) {
        CBox b = {AREA.x + (MARGEM + i * (BOTAO + ESPACO)) * S, AREA.y + (AREA.h - BOTAO * S) / 2.0, BOTAO * S, BOTAO * S};
        b.round();
        if (m_sobre) {
            if (!m_icones[i])
                m_icones[i] = cristal(i, CORES[i], static_cast<int>(std::round((BOTAO + 2) * S)));
            if (m_icones[i]) {
                CBox c = {b.x + (b.w - m_icones[i]->m_size.x) / 2.0, b.y + (b.h - m_icones[i]->m_size.y) / 2.0, m_icones[i]->m_size.x, m_icones[i]->m_size.y};
                c.round();
                c.rot = GIRO;
                g_pHyprOpenGL->renderTexture(ctx, m_icones[i], c, {.a = a});
                continue;
            }
        }
        // Janela sem foco: bolinhas apagadas.
        auto c = FOCADA || m_sobre ? CORES[i] : cor(cfg.inativo);
        c.a *= a;
        g_pHyprOpenGL->renderRect(ctx, b, c, {.round = static_cast<int>(b.w / 2), .roundingPower = 2.F});
    }
    if (m_sobre && FEITO < 1.0)
        g_pEventLoopManager->doLater([caixa = DECO] { g_pHyprRenderer->damageBox(caixa); });

    g_pHyprOpenGL->scissor(ctx, nullptr);
}

static void novaJanela(PHLWINDOW w) {
    if (std::ranges::any_of(w->presentation().decorations(), [](const auto& d) { return d->getDisplayName() == "NeveBotoes"; }))
        return;
    HyprlandAPI::addWindowDecoration(PHANDLE, w, makeShared<CBarra>(w));
}

// Só para a configuração Lua saber que o plugin está carregado.
static int carregado(lua_State*) {
    return 0;
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;
    // Depois de atualizar o Hyprland é preciso recompilar; sem isto ele travaria.
    if (std::string{__hyprland_api_get_hash()} != __hyprland_api_get_client_hash()) {
        HyprlandAPI::addNotification(PHANDLE, "[nevebotoes] Recompile: o Hyprland foi atualizado", CHyprColor{1.0, 0.4, 0.2, 1.0}, 8000);
        throw std::runtime_error("[nevebotoes] versão diferente");
    }

    cfg.ligado   = makeShared<Config::Values::CBoolValue>("plugin:nevebotoes:enabled", "Liga as barras", true);
    cfg.altura   = makeShared<Config::Values::CIntValue>("plugin:nevebotoes:height", "Altura da barra", 34);
    cfg.texto    = makeShared<Config::Values::CIntValue>("plugin:nevebotoes:text_size", "Tamanho do título", 12);
    cfg.fundo    = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:bar_color", "Cor da barra", 0xe0121b2c);
    cfg.corTexto = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:text_color", "Cor do título", 0xfff2f2f7);
    cfg.inativo  = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:inactive_color", "Botões sem foco", 0xff4a5266);
    cfg.fonte    = makeShared<Config::Values::CStringValue>("plugin:nevebotoes:font", "Fonte", "JetBrainsMono Nerd Font");
    cfg.fechar    = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:close_color", "Botão fechar", 0xffff7b86);
    cfg.minimizar = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:minimize_color", "Botão minimizar", 0xffffc96b);
    cfg.maximizar = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:maximize_color", "Botão maximizar", 0xff6fd6b8);
    cfg.simbolo   = makeShared<Config::Values::CColorValue>("plugin:nevebotoes:symbol_color", "Símbolo dentro do botão", 0xcc121b2c);
    cfg.menu = makeShared<Config::Values::CStringValue>("plugin:nevebotoes:menu_command", "Comando do botão verde (segurar ou direito)", "");
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.menu);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.fechar);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.minimizar);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.maximizar);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.simbolo);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.ligado);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.altura);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.texto);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.fundo);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.corTexto);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.inativo);
    HyprlandAPI::addConfigValueV2(PHANDLE, cfg.fonte);
    HyprlandAPI::addLuaFunction(PHANDLE, "nevebotoes", "loaded", ::carregado);
    // Avisa a configuração de que esta versão aceita menu_command.
    HyprlandAPI::addLuaFunction(PHANDLE, "nevebotoes", "menu", ::carregado);

    static auto abriu = Event::bus()->m_events.window.open.listen([](PHLWINDOW w) { novaJanela(w); });
    static auto releu = Event::bus()->m_events.config.reloaded.listen([] {
        for (auto* b : barras)
            b->recarregar();
    });

    for (auto& w : Desktop::windowState()->windows())
        if (!w->isHidden() && validMapped(w))
            novaJanela(w);

    HyprlandAPI::reloadConfig();
    return {"nevebotoes", "Botões de janela no estilo do tema Neve", "Neve", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_pHyprRenderer->context().m_pass.removeAllOfType("CNevePasse");
}
