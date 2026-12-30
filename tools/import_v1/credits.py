"""Embed author, attribution URL and changes in the application bundles."""
import json
from pathlib import Path
from intake import EXCLUDED, RECEIPT, ROOT

MODELS = {
    'corvette_stingray.glb': 'Stingray',
    'reto_tokio.glb': 'Reto Tokio',
    'free_bmw_m3_e30.glb': 'E30',
    'silvia_s15.glb': 'Silvia V1',
    'POLYCIA CAR.glb': 'Thunderbolt',
    'basic_human_male.glb': 'HUMAN M',
    'basic_human_female.glb': 'HUMAN F',
    'prom_suit MALE.glb': 'Gala',
    'touka_clothing_-_tokyo_ghoul FEMALE.glb': 'Metrô',
    'mask.glb': 'Máscara Oni',
    'joker_mask.glb': 'Máscara Sorriso',
}
HEADER = """TOKYO-DRIFT • Modelos adaptados
Licença Creative Commons Atribuição 4.0 Internacional
https://creativecommons.org/licenses/by/4.0/

Os modelos listados abaixo foram entregues na versão AssenstV1 do projeto.
Mudanças da equipe TOKYO-DRIFT nos veículos incluem redução de polígonos,
conversão de materiais, texturas, escala, orientação, regiões de deformação,
rodas e pivôs. As especificações de condução pertencem à simulação do S15.
As bases HUMAN receberam escala em metros, novo esqueleto, roupa e
acessórios. As máscaras e roupas tiveram malhas e texturas reduzidas,
pivôs ajustados e, nas roupas, novos pesos de articulação.
Os autores originais não patrocinam o projeto. Marcas, nomes e direitos de
terceiros permanecem com os respectivos titulares.
"""


def credits():
    sources = {k: v for a in json.loads(RECEIPT.read_text())['files'].values()
               for k, v in a['models'].items()}
    output = HEADER
    for file, name in MODELS.items():
        m = sources[file]
        if file in EXCLUDED or not m['license'].startswith('CC-BY-4.0 '):
            raise ValueError(file)
        output += f"\n{name} • {m['title']}\n{m['author']}\n{m['source']}\n"
    return output


if __name__ == '__main__':
    (ROOT/'ui/AssenstV1-license.txt').write_text(credits(), encoding='utf8')
