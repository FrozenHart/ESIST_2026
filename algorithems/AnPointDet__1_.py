from ultralytics import YOLO
import cv2
import numpy as np
from pathlib import Path
import os
from tkinter import Tk, filedialog
import math

output_folder = r"d:\FEUP\Mestrado\2ºsemestre\EIST\Team15\Images\TesteYOLO"
os.makedirs(output_folder, exist_ok=True)

nomes_pontos = [
    "Ponto Ref 1 (verde) - 100cm",
    "Ponto Ref 2 (verde) - 100cm",
    "Cernelha (topo frente)",
    "Chao frente",
    "Anca (topo tras)",
    "Chao tras",
    "B1 inicio (ombro)",
    "B1 fim (ilio/anca)"
]

def calcular_distancia(p1, p2):
    return math.sqrt((p2[0] - p1[0])**2 + (p2[1] - p1[1])**2)

# =========================================================================
# FUNÇÕES DE DETEÇÃO DE REFERÊNCIA (LASER / RÉGUA)
# =========================================================================

def detectar_pontos_laser(img, mask_vaca=None, max_pontos=2):
    h, w = img.shape[:2]
    ycrcb = cv2.cvtColor(img, cv2.COLOR_BGR2YCrCb)
    Y, Cr, Cb = cv2.split(ycrcb)

    centro_mask = cv2.inRange(Y, 200, 255)
    if mask_vaca is not None:
        centro_mask = cv2.bitwise_and(centro_mask, mask_vaca)

    anel_mask = cv2.bitwise_and(cv2.inRange(Cr, 155, 255), cv2.inRange(Cb, 80, 130))

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    centro_mask = cv2.morphologyEx(centro_mask, cv2.MORPH_OPEN, kernel)
    centro_mask = cv2.dilate(centro_mask, kernel, iterations=2)

    contours, _ = cv2.findContours(centro_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

    candidatos = []
    for cnt in contours:
        area = cv2.contourArea(cnt)
        if area < 3 or area > 800: continue
        perimeter = cv2.arcLength(cnt, True)
        if perimeter == 0: continue
        circularity = 4 * math.pi * area / (perimeter ** 2)
        if circularity < 0.45: continue
        M = cv2.moments(cnt)
        if M['m00'] == 0: continue
        
        cx = int(M['m10'] / M['m00'])
        cy = int(M['m01'] / M['m00'])

        r_centro = max(4, int(np.sqrt(area / np.pi) + 2))
        r_fora   = r_centro + 12

        donut = np.zeros((h, w), dtype=np.uint8)
        cv2.circle(donut, (cx, cy), r_fora,   255, -1)
        cv2.circle(donut, (cx, cy), r_centro,   0, -1)

        pixels_laranja = cv2.countNonZero(cv2.bitwise_and(anel_mask, donut))
        area_donut     = np.pi * (r_fora**2 - r_centro**2)
        racio          = pixels_laranja / max(area_donut, 1)

        if racio > 0.06:
            score = area * racio * circularity * 100
            candidatos.append((score, cx, cy))

    candidatos.sort(reverse=True)
    resultado = []
    for score, cx, cy in candidatos:
        if all(np.sqrt((cx - px)**2 + (cy - py)**2) >= 30 for _, px, py in resultado):
            resultado.append((score, cx, cy))
        if len(resultado) >= max_pontos: break

    return [(cx, cy) for _, cx, cy in resultado]

def detectar_pontos_verdes_regua(img, mask_regua=None, max_pontos=2):
    h, w = img.shape[:2]
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    
    h_min, h_max = 54, 84      
    s_min = 230                 
    v_min = 50                  
    
    mask = cv2.inRange(hsv, (h_min, s_min, v_min), (h_max, 255, 255))
    if mask_regua is not None:
        mask = cv2.bitwise_and(mask, mask_regua)
    
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, kernel)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, kernel)
    mask = cv2.dilate(mask, kernel, iterations=1)
    
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    
    candidatos = []
    for cnt in contours:
        area = cv2.contourArea(cnt)
        if area < 10 or area > 2000: continue
        perimeter = cv2.arcLength(cnt, True)
        if perimeter == 0: continue
        circularity = 4 * math.pi * area / (perimeter ** 2)
        if circularity < 0.4: continue
        M = cv2.moments(cnt)
        if M['m00'] == 0: continue
        
        cx = int(M['m10'] / M['m00'])
        cy = int(M['m01'] / M['m00'])
        
        score = area * circularity * 100
        candidatos.append((score, cx, cy))
    
    candidatos.sort(reverse=True)
    resultado = []
    for score, cx, cy in candidatos:
        if all(np.sqrt((cx - px)**2 + (cy - py)**2) >= 30 for _, px, py in resultado):
            resultado.append((score, cx, cy))
        if len(resultado) >= max_pontos: break
    
    return [(cx, cy) for _, cx, cy in resultado]

# =========================================================================
# EXTRAÇÃO GEOMÉTRICA (Mantém-se o Palpite Automático)
# =========================================================================

def detetar_pontos_anatomicos_heuristicos(mask_vaca):
    pontos = {}
    contours, _ = cv2.findContours(mask_vaca, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours: return pontos
    
    c = max(contours, key=cv2.contourArea)
    x, y, w, h = cv2.boundingRect(c)
    
    top_profile = {}
    bottom_profile = {}
    for pt in c:
        pt_x, pt_y = pt[0][0], pt[0][1]
        if pt_x not in top_profile or pt_y < top_profile[pt_x]:
            top_profile[pt_x] = pt_y
        if pt_x not in bottom_profile or pt_y > bottom_profile[pt_x]:
            bottom_profile[pt_x] = pt_y

    M = cv2.moments(mask_vaca)
    centro_massa_x = int(M["m10"] / M["m00"]) if M["m00"] != 0 else int(x + w / 2)
    centro_caixa_x = x + w / 2
    facing_right = centro_massa_x < centro_caixa_x

    if facing_right:
        x_cernelha_busca = [px for px in top_profile.keys() if x + w*0.45 <= px <= x + w*0.75]
        x_anca_busca = [px for px in top_profile.keys() if x + w*0.10 <= px <= x + w*0.35]
    else:
        x_cernelha_busca = [px for px in top_profile.keys() if x + w*0.25 <= px <= x + w*0.55]
        x_anca_busca = [px for px in top_profile.keys() if x + w*0.65 <= px <= x + w*0.90]

    if x_cernelha_busca:
        c_x = min(x_cernelha_busca, key=lambda px: top_profile[px])
        pontos['cernelha'] = (c_x, top_profile[c_x])
    else:
        c_x = int(x + w*0.75) if facing_right else int(x + w*0.25)
        pontos['cernelha'] = (c_x, y)

    if x_anca_busca:
        a_x = min(x_anca_busca, key=lambda px: top_profile[px])
        pontos['anca'] = (a_x, top_profile[a_x])
    else:
        a_x = int(x + w*0.25) if facing_right else int(x + w*0.75)
        pontos['anca'] = (a_x, y)

    meio_x = int(x + w / 2)
    if facing_right:
        pts_frente = [bottom_profile[px] for px in bottom_profile.keys() if px > meio_x]
        pts_tras = [bottom_profile[px] for px in bottom_profile.keys() if px <= meio_x]
    else:
        pts_frente = [bottom_profile[px] for px in bottom_profile.keys() if px < meio_x]
        pts_tras = [bottom_profile[px] for px in bottom_profile.keys() if px >= meio_x]

    pontos['chao_frente'] = (pontos['cernelha'][0], max(pts_frente) if pts_frente else y + h)
    pontos['chao_tras'] = (pontos['anca'][0], max(pts_tras) if pts_tras else y + h)

    def buscar_extremo_na_mascara(x_min, x_max, y_min, y_max, procurar_max_x):
        x_min, x_max = int(max(0, x_min)), int(min(mask_vaca.shape[1], x_max))
        y_min, y_max = int(max(0, y_min)), int(min(mask_vaca.shape[0], y_max))
        if y_max <= y_min or x_max <= x_min: return None
        roi = mask_vaca[y_min:y_max, x_min:x_max]
        ys, xs = np.where(roi == 255)
        if len(xs) > 0:
            idx = np.argmax(xs) if procurar_max_x else np.argmin(xs)
            return (x_min + xs[idx], y_min + ys[idx])
        return None

    dist_espinha = abs(c_x - a_x)

    if facing_right:
        x_max_seguro_ombro = (x + w) - (w * 0.08)
        ombro_pt = buscar_extremo_na_mascara(c_x, x_max_seguro_ombro, y + h*0.35, y + h*0.70, procurar_max_x=True)
        if not ombro_pt: ombro_pt = (int(c_x + dist_espinha*0.25), int(y + h*0.45))

        x_min_seguro_isquio = x + (w * 0.03)
        isquio_pt = buscar_extremo_na_mascara(x_min_seguro_isquio, a_x, y + h*0.15, y + h*0.45, procurar_max_x=False)
        if not isquio_pt: isquio_pt = (int(a_x - dist_espinha*0.15), int(y + h*0.25))
    else:
        x_min_seguro_ombro = x + (w * 0.08)
        ombro_pt = buscar_extremo_na_mascara(x_min_seguro_ombro, c_x, y + h*0.35, y + h*0.70, procurar_max_x=False)
        if not ombro_pt: ombro_pt = (int(c_x - dist_espinha*0.25), int(y + h*0.45))

        x_max_seguro_isquio = (x + w) - (w * 0.03)
        isquio_pt = buscar_extremo_na_mascara(a_x, x_max_seguro_isquio, y + h*0.15, y + h*0.45, procurar_max_x=True)
        if not isquio_pt: isquio_pt = (int(a_x + dist_espinha*0.15), int(y + h*0.25))

    pontos['b1_inicio'] = ombro_pt
    pontos['b1_fim'] = isquio_pt

    return pontos

# =========================================================================
# FLUXO PRINCIPAL
# =========================================================================

root = Tk()
root.withdraw()
root.attributes('-topmost', True)

img_path = filedialog.askopenfilename(
    title="Selecione uma imagem do bovino",
    initialdir=r"d:\FEUP\Mestrado\2ºsemestre\EIST\Team15\Images",
    filetypes=[("Imagens", "*.jpg *.jpeg *.png *.JPG *.JPEG *.PNG"), ("Todos os ficheiros", "*.*")]
)
root.destroy()

if not img_path: exit()

img_path = Path(img_path)
print(img_path.name)

model = YOLO('yolov8n-seg.pt')
img = cv2.imread(str(img_path))
if img is None: exit()

img_original = img.copy()
img_display = img.copy()

results = model(img, classes=[19], verbose=False)

h, w = img_display.shape[:2]
max_width, max_height, scale = 1280, 720, 1.0

if w > max_width or h > max_height:
    scale = min(max_width / w, max_height / h)
    new_w, new_h = int(w * scale), int(h * scale)
    img_display = cv2.resize(img_display, (new_w, new_h))
    img_original = cv2.resize(img_original, (new_w, new_h))

mascaras_individuais = []
mask_vaca_laser = None

if len(results[0].boxes) > 0 and results[0].masks is not None:
    h_orig, w_orig = img.shape[:2]
    mask_todas = np.zeros((h_orig, w_orig), dtype=np.uint8)
    for _m in results[0].masks.data:
        _m_res = cv2.resize(_m.cpu().numpy(), (w_orig, h_orig))
        mask_binaria = (_m_res > 0.5).astype(np.uint8) * 255
        mascaras_individuais.append(mask_binaria)
        mask_todas = np.maximum(mask_todas, mask_binaria)
    mask_vaca_laser = mask_todas

pontos_laser = detectar_pontos_laser(img, mask_vaca_laser) if mask_vaca_laser is not None else []
pontos_verdes = detectar_pontos_verdes_regua(img, mask_regua=None, max_pontos=2)

pontos_marcados = []
usou_regua = False

if pontos_verdes:
    usou_regua = True
    pontos_marcados = [(int(p[0] * scale), int(p[1] * scale)) for p in pontos_verdes]
elif pontos_laser:
    pontos_marcados = [(int(p[0] * scale), int(p[1] * scale)) for p in pontos_laser]

if len(pontos_marcados) == 2 and mascaras_individuais:
    print("A calcular pontos anatómicos automaticamente na vaca selecionada...")
    ref_x, ref_y = pontos_marcados[0]
    mask_vaca_alvo = None
    
    for mascara in mascaras_individuais:
        mask_scaled = cv2.resize(mascara, (img_display.shape[1], img_display.shape[0]))
        if mask_scaled[ref_y, ref_x] == 255 and not usou_regua:
            mask_vaca_alvo = mask_scaled
            break
            
    if mask_vaca_alvo is None:
        mask_maior = max(mascaras_individuais, key=lambda m: cv2.countNonZero(m))
        mask_vaca_alvo = cv2.resize(mask_maior, (img_display.shape[1], img_display.shape[0]))

    pontos_auto = detetar_pontos_anatomicos_heuristicos(mask_vaca_alvo)
    
    if len(pontos_auto) == 6:
        pontos_marcados.extend([pontos_auto['cernelha'], pontos_auto['chao_frente'], pontos_auto['anca'], pontos_auto['chao_tras'], pontos_auto['b1_inicio'], pontos_auto['b1_fim']])

# =========================================================================
# CALLBACK DRAG AND DROP (Nova Interface de Ajuste)
# =========================================================================
dragging_idx = -1

def redraw_image():
    global img_display
    img_display = img_original.copy()
    cores = [(0,255,0),(0,255,0),(0,255,255),(0,255,255),(255,0,0),(255,0,0),(0,165,255),(0,165,255)]
    
    for i, ponto in enumerate(pontos_marcados):
        cv2.circle(img_display, ponto, 6, cores[i], -1)
        cv2.putText(img_display, str(i+1), (ponto[0]+15, ponto[1]-10), cv2.FONT_HERSHEY_SIMPLEX, 0.6, cores[i], 2)
    
    if len(pontos_marcados) >= 2: cv2.line(img_display, pontos_marcados[0], pontos_marcados[1], (0, 255, 255), 2)
    if len(pontos_marcados) >= 4: cv2.line(img_display, pontos_marcados[2], pontos_marcados[3], (0, 255, 0), 3)
    if len(pontos_marcados) >= 6: cv2.line(img_display, pontos_marcados[4], pontos_marcados[5], (255, 0, 0), 3)
    if len(pontos_marcados) >= 8: cv2.line(img_display, pontos_marcados[6], pontos_marcados[7], (0, 165, 255), 3)
    
    if len(pontos_marcados) == 8:
        cv2.putText(img_display, "ARRASTE os pontos para corrigir. Pressione ENTER para finalizar.", (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 0), 2)
    else:
        instrucao_idx = len(pontos_marcados)
        cv2.putText(img_display, f"Clique: {nomes_pontos[instrucao_idx]}", (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (255, 255, 255), 2)

def mouse_callback(event, x, y, flags, param):
    global pontos_marcados, dragging_idx
    
    if event == cv2.EVENT_LBUTTONDOWN:
        if len(pontos_marcados) == 8:
            # Verifica se o clique foi perto de algum ponto existente (Tolerância de 15 píxeis)
            for i, pt in enumerate(pontos_marcados):
                if math.sqrt((x - pt[0])**2 + (y - pt[1])**2) < 15:
                    dragging_idx = i
                    break
        elif len(pontos_marcados) < 8:
            pontos_marcados.append((x, y))
            redraw_image()
            cv2.imshow('Marcar Pontos', img_display)
            
    elif event == cv2.EVENT_MOUSEMOVE:
        if dragging_idx != -1:
            pontos_marcados[dragging_idx] = (x, y)
            redraw_image()
            cv2.imshow('Marcar Pontos', img_display)
            
    elif event == cv2.EVENT_LBUTTONUP:
        dragging_idx = -1

cv2.namedWindow('Marcar Pontos')
cv2.setMouseCallback('Marcar Pontos', mouse_callback)

redraw_image()
cv2.imshow('Marcar Pontos', img_display)

while True:
    key = cv2.waitKey(1) & 0xFF
    if key == 27: # ESC
        cv2.destroyAllWindows()
        exit()
    elif key == ord('r') or key == ord('R'):
        pontos_marcados = []
        redraw_image()
        cv2.imshow('Marcar Pontos', img_display)
    elif key == 13 and len(pontos_marcados) == 8: # ENTER
        break

cv2.destroyAllWindows()

# =========================================================================
# EXPORTAÇÃO DOS CÁLCULOS FINAIS
# =========================================================================
if len(pontos_marcados) == 8:
    pontos_reais = [(int(p[0]/scale), int(p[1]/scale)) for p in pontos_marcados]
    ref1, ref2, cernelha, chao_frente, anca, chao_tras, b1_inicio, b1_fim = pontos_reais
    
    dist_ref_pixels = calcular_distancia(ref1, ref2)
    dist_ref_cm = 100.0 if usou_regua else 32.0
    pixels_por_cm = dist_ref_pixels / dist_ref_cm
    
    a1_cm = calcular_distancia(cernelha, chao_frente) / pixels_por_cm
    a2_cm = calcular_distancia(anca, chao_tras) / pixels_por_cm
    b1_cm = calcular_distancia(b1_inicio, b1_fim) / pixels_por_cm
    
    print(f'a1 - {a1_cm:.2f} cm')
    print(f'a2 - {a2_cm:.2f} cm')
    print(f'b1 - {b1_cm:.2f} cm')
    
    img_debug = cv2.imread(str(img_path))
    cor_ref = (0, 255, 0) if usou_regua else (0, 0, 255)
    texto_ref = "100 cm (1 metro)" if usou_regua else "32 cm"
    
    cv2.circle(img_debug, ref1, 7, cor_ref, -1)
    cv2.circle(img_debug, ref2, 7, cor_ref, -1)
    cv2.line(img_debug, ref1, ref2, (0, 255, 255), 3)
    cv2.putText(img_debug, texto_ref, ((ref1[0] + ref2[0])//2, (ref1[1] + ref2[1])//2 - 10), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 255), 2)
    
    cv2.circle(img_debug, cernelha, 7, (0, 255, 0), -1)
    cv2.circle(img_debug, chao_frente, 7, (0, 255, 0), -1)
    cv2.line(img_debug, cernelha, chao_frente, (0, 255, 0), 4)
    cv2.putText(img_debug, f"a1: {a1_cm:.1f}cm", (cernelha[0] + 15, (cernelha[1] + chao_frente[1])//2), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 0), 2)
    
    cv2.circle(img_debug, anca, 7, (255, 0, 0), -1)
    cv2.circle(img_debug, chao_tras, 7, (255, 0, 0), -1)
    cv2.line(img_debug, anca, chao_tras, (255, 0, 0), 4)
    cv2.putText(img_debug, f"a2: {a2_cm:.1f}cm", (anca[0] - 120, (anca[1] + chao_tras[1])//2), cv2.FONT_HERSHEY_SIMPLEX, 1, (255, 0, 0), 2)
    
    cv2.circle(img_debug, b1_inicio, 7, (0, 165, 255), -1)
    cv2.circle(img_debug, b1_fim, 7, (0, 165, 255), -1)
    cv2.line(img_debug, b1_inicio, b1_fim, (0, 165, 255), 4)
    cv2.putText(img_debug, f"b1: {b1_cm:.1f}cm", ((b1_inicio[0] + b1_fim[0])//2, (b1_inicio[1] + b1_fim[1])//2 - 15), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 165, 255), 2)
    
    sufixo = '_regua_debug.jpg' if usou_regua else '_debug.jpg'
    debug_path = os.path.join(output_folder, img_path.stem + sufixo)
    cv2.imwrite(debug_path, img_debug)
    print(f"Imagem guardada: {debug_path}")