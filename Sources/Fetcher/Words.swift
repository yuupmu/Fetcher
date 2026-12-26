import Foundation

/// 태그 이름과 검색어의 언어별 단어표.
/// 태그|검색에 쓸 영어 단어|ko|ja|zh-Hans|zh-Hant|es|fr|de|pt|it|ru  (쉼표로 여러 단어, 첫 단어가 화면 표시 이름)
/// "+" 로 시작하면 태그가 아니라 검색어 전용, "=" 로 시작하는 단어는 화면 표시 전용입니다.
enum Words {
    static let langs = ["ko", "ja", "zh-Hans", "zh-Hant", "es", "fr", "de", "pt", "it", "ru"]
    static let table = """
    Drums|drums|드럼|ドラム|鼓组,鼓|鼓組,鼓|Batería,Tambor,Tambores|=Drums,Batterie,Tambour|=Drums,Schlagzeug,Trommel,Trommeln|Bateria,Tambores|Batteria,Tamburo|Ударные,Барабан,Барабаны,Драм
    Kicks|kick|킥,베이스드럼|キック,バスドラム,バスドラ|底鼓,大鼓,踢鼓|大鼓,底鼓,踢鼓|Bombos,Bombo|=Kicks,Grosse caisse|=Kicks,Basstrommel|Bumbo,Bumbos|Cassa,Grancassa|Кик,Бочка
    Snares|snare|스네어|スネア,スネアドラム|军鼓,小鼓|小鼓,軍鼓|Cajas,Caja,Tarola|=Snares,Caisse claire|=Snares,Kleine Trommel|Caixa|Rullante,Rullanti|Снейр,Малый барабан
    Claps|clap|클랩,박수|クラップ,手拍子|拍手,拍掌|拍手,拍掌|Palmadas,Palmas|=Claps|=Claps,Klatschen|Palmas|Battimani|Клэп,Хлопок,Хлопки
    Snaps|snap|스냅,핑거스냅|スナップ,指パッチン|响指|響指|Chasquidos,Chasquido|=Snaps,Claquements|=Snaps,Fingerschnippen|Estalos,Estalo|Schiocchi|Щелчки,Щелчок
    Hats|hats|하이햇,햇|ハイハット,ハット|踩镲|踩鈸,踩鑔|=Hi-hats,Charles|=Hi-hats,Charleys,Charley|=Hi-Hats|Chimbal,Chimbau|Charleston|Хай-хэт,Хайхэт,Хэт
    Open Hats|open hats|=오픈 하이햇|=オープンハイハット|开镲|開鈸,開鑔|=Hi-hats abiertos|=Hi-hats ouverts|=Offene Hi-Hats|=Chimbal aberto|=Charleston aperto|=Открытый хай-хэт
    Closed Hats|closed hats|=클로즈드 하이햇|=クローズドハイハット|闭镲|閉鈸,閉鑔|=Hi-hats cerrados|=Hi-hats fermés|=Geschlossene Hi-Hats|=Chimbal fechado|=Charleston chiuso|=Закрытый хай-хэт
    +|open|오픈|オープン|||Abierto|Ouvert|Offen,Offene|Aberto|Aperto|Открытый
    +|closed|클로즈드,클로즈|クローズド,クローズ|||Cerrado|Fermé|Geschlossen,Geschlossene|Fechado|Chiuso|Закрытый
    Cymbals|cymbals|심벌|シンバル|镲片,镲,钹|鈸,鑔,銅鈸|Platillos,Platillo|Cymbales,Cymbale|=Cymbals,Becken|Pratos,Prato|Piatti,Piatto|Тарелки,Тарелка
    Crashes|crash|크래시,크래쉬|クラッシュ|碎音镲|碎音鈸||||||Крэш
    Rides|ride|라이드|ライド|叮叮镲|節奏鈸||||||Райд
    Toms|toms|탐|タム|通鼓,嗵鼓|筒鼓,通鼓||||||Томы
    Rims|rims|림샷,림|リムショット,リム|鼓边|鼓邊||||||Римшот
    Percussion|percussion|퍼커션|パーカッション|打击乐,打击|打擊樂,打擊|Percusión|=Percussions|=Percussion,Perkussion|Percussão|Percussioni,Percussione|Перкуссия
    Shakers|shakers|셰이커,쉐이커|シェイカー,シェーカー|沙锤|沙鎚,沙槌||||Chocalho||Шейкер
    Tambourine|tambourine|탬버린|タンバリン|铃鼓|鈴鼓|Pandereta|Tambourin|Tamburin|Pandeireta,Pandeiro|Tamburello|Бубен
    808s|808||||||||||
    Breaks|breaks|브레이크|ブレイク,ブレイクビーツ|碎拍|碎拍||||||Брейк,Брейкбит
    Fills|fills|필인,필|フィル,フィルイン|过门|過門|Redobles,Redoble|||Viradas,Virada||Сбивка
    Bass|bass|베이스|ベース|贝斯,低音|貝斯,低音|Bajo,Bajos|Basse|=Bass,Bässe|Baixo,Baixos|Basso,Bassi|Бас
    Reese|reese|리스|リース||||||||Риз
    Sub|sub|서브|サブ|超低音|超低音||||||Саб
    Synth|synth|신스|シンセ|合成器|合成器|Sintetizador,Sinte|Synthé,Synthétiseur|=Synth,Synthesizer|Sintetizador|Sintetizzatore,Sintetizzatori|Синт,Синтезатор
    Leads|leads|리드|リード|主音|主音||||||Лид
    Pads|pads|패드|パッド|铺底|鋪底||||||Пэд
    Plucks|plucks|플럭|プラック|拨奏|撥奏||||||Плак
    Arps|arps|아르페지오|アルペジオ|琶音|琶音|Arpegios,Arpegio|Arpèges,Arpège|=Arpeggios|Arpejos,Arpejo|Arpeggi|Арпеджио
    Stabs|stabs|스탭|スタブ||||||||Стэб
    Chords|chords|코드|コード,和音|和弦|和弦|Acordes,Acorde|Accords,Accord|Akkorde,Akkord|Acordes,Acorde|Accordi,Accordo|Аккорды,Аккорд
    Melody|melody|멜로디|メロディー,メロディ|旋律|旋律|Melodía,Melodías|Mélodie,Mélodies|Melodie,Melodien|Melodia,Melodias|Melodia,Melodie|Мелодия,Мелодии
    Keys|keys|건반|鍵盤,キーボード|键盘|鍵盤|Teclas,Teclado|Claviers,Clavier|=Keys,Tasten|Teclas,Teclado|Tastiere,Tastiera|Клавиши,Клавишные
    Piano|piano|피아노|ピアノ|钢琴|鋼琴|||=Piano,Klavier||Pianoforte|Пианино,Фортепиано,Рояль
    Guitar|guitar|기타|ギター|吉他|吉他|Guitarra,Guitarras|Guitare,Guitares|Gitarre,Gitarren|Guitarra,Guitarras|Chitarra,Chitarre|Гитара
    Strings|strings|스트링,현악|ストリングス,弦楽|弦乐|弦樂|Cuerdas,Cuerda|Cordes,Corde|Streicher|Cordas,Corda|Archi|Струнные
    Brass|brass|브라스,금관|ブラス,金管|铜管|銅管|Metales|Cuivres,Cuivre|Blechbläser|Metais|Ottoni|Медные
    Winds|winds|목관|木管|木管|木管|Vientos|=Bois|Holzbläser|Sopros|Fiati,Legni|Духовые
    +|flute|플루트|フルート|长笛|長笛|Flauta|Flûte,Flûtes|Flöte,Flöten|Flauta|Flauto,Flauti|Флейта
    Bells & Mallets|bell|벨|ベル|钟琴,铃|鐘琴,鈴|Campanas,Campana|Cloches,Cloche|Glocken,Glocke|Sinos,Sino|Campane,Campana|Колокольчики,Колокол
    Vocals|vocals|보컬,목소리|ボーカル,ヴォーカル,声|人声,声乐|人聲,聲樂|Voces,Voz|Voix|=Vocals,Gesang,Stimme,Stimmen|Vocais,Vozes,Voz|Voci,Voce|Вокал,Голос
    Vocal Chops|vocal chops|=보컬 찹|=ボーカルチョップ|=人声切片|=人聲切片||||||
    Chants & Shouts|chants|챈트,샤우트|チャント,シャウト,掛け声|喊声,口号|喊聲,口號|Cánticos,Gritos|=Chants et cris|=Chants & Shouts,Sprechchöre,Rufe|Cantos,Gritos|Urla|Крики
    Phrases|phrases|프레이즈|フレーズ|乐句|樂句|Frases,Frase||Phrasen|Frases,Frase|Frasi|Фразы,Фраза
    +|choir|합창|合唱|合唱|合唱|Coro,Coros|Chœur,Choeur|Chöre|Coro|Coro,Cori|Хор
    FX|fx|효과음,이펙트|効果音,エフェクト|音效,效果|音效,效果|Efectos,Efecto|Effets,Effet|=FX,Effekte,Effekt|Efeitos,Efeito|Effetti,Effetto|Эффекты,Эффект
    Risers|risers|라이저,업리프터|ライザー,アップリフター|上升音效,上升|上升音效,上升|Subidas,Subida|Montées,Montée||Subidas,Subida||Райзер,Райзеры
    Downlifters|downlifters|다운리프터|ダウンリフター|下降音效,下降|下降音效,下降|Bajadas,Bajada|Descentes,Descente||Descidas,Descida||Даунлифтер
    Sweeps|sweeps|스윕|スウィープ,スイープ|扫频|掃頻|Barridos,Barrido|Balayages,Balayage||Varreduras||Свип
    Impacts|impacts|임팩트|インパクト|冲击,撞击|衝擊,撞擊|Impactos,Impacto|=Impacts|=Impacts,Einschläge|Impactos,Impacto|Impatti,Impatto|Удары,Удар
    Reverse|reverse|리버스|リバース,逆再生|反向,倒放|反向,倒放|Reverso,Invertido|Inversé|=Reverse,Rückwärts|Reverso|Inverso|Реверс
    Buildups|buildups|빌드업|ビルドアップ|蓄势|蓄勢||||||Билдап,Нарастание
    Glitch|glitch|글리치|グリッチ|故障|故障||||||Глитч
    Noise|noise|노이즈,잡음|ノイズ|噪音,噪声|噪音,噪聲|Ruido,Ruidos|Bruit,Bruits|=Noise,Rauschen,Geräusch|Ruído,Ruídos|Rumore,Rumori|Шум
    Atmosphere|atmosphere|분위기|アトモスフィア,環境音,雰囲気|氛围,环境音|氛圍,環境音|Atmósfera,Ambiente|Atmosphère,Ambiance|Atmosphäre|Atmosfera,Ambiente|Atmosfera,Ambiente|Атмосфера
    Drum & Bass|dnb|드럼앤베이스,디앤비|ドラムンベース|鼓打贝斯|鼓打貝斯||||||Драм-н-бейс,Днб
    Neurofunk|neurofunk|뉴로펑크|ニューロファンク||||||||Нейрофанк
    Liquid DnB|liquid|=리퀴드 DnB,리퀴드|=リキッド DnB,リキッド||||||||Ликвид
    Jungle|jungle|정글|ジャングル|丛林|叢林||||||Джангл
    Dubstep|dubstep|덥스텝|ダブステップ|回响贝斯|迴響貝斯||||||Дабстеп
    Trap|trap|트랩|トラップ|陷阱|陷阱||||||Трэп
    Drill|drill|드릴|ドリル||||||||Дрилл
    Phonk|phonk|퐁크|フォンク||||||||Фонк
    UK Garage|garage|=UK 개러지,개러지|=UKガラージ,ガラージ|车库|車庫||||||Гэридж
    House|house|하우스|ハウス|浩室|浩室||||||Хаус
    Future House|future house|퓨처 하우스|フューチャーハウス|未来浩室|未來浩室||||||
    Afro House|afro house|아프로 하우스|アフロハウス|非洲浩室|非洲浩室||||||
    Tech House|tech house|테크 하우스|テックハウス|科技浩室|科技浩室||||||
    Deep House|deep house|딥 하우스,딥하우스|ディープハウス|深度浩室|深度浩室||||||
    Slap House|slap house|슬랩 하우스|スラップハウス||||||||
    Disco|disco|디스코|ディスコ|迪斯科|迪斯可||||||Диско
    Techno|techno|테크노|テクノ|科技舞曲|鐵克諾,科技舞曲||||||Техно
    Trance|trance|트랜스|トランス|出神|出神||||||Транс
    Hardstyle|hardstyle|하드스타일|ハードスタイル||||||||Хардстайл
    Electro|electro|일렉트로|エレクトロ|电子|電子||||||Электро
    EDM|edm||||||||||
    Moombahton|moombahton|뭄바톤|ムーンバートン||||||||
    Hip Hop|hip hop|힙합|ヒップホップ|嘻哈|嘻哈||||||Хип-хоп
    Pop|pop|팝|ポップ|流行|流行||||||Поп
    Ambient|ambient,atmosphere|앰비언트|アンビエント|环境音乐|環境音樂||||||Эмбиент
    +|loop|루프|ループ|循环|循環|Bucle,Bucles|Boucle,Boucles|Schleife,Schleifen|||Луп,Лупы
    +|oneshot|원샷|ワンショット|单发|單發||||||Ваншот
    """
    /// 언어 → 태그 → 표시 이름
    private(set) static var names = [String: [String: String]]()
    /// 정리한 단어 → 태그
    private(set) static var tagOf = [String: String]()
    /// 정리한 단어 → 영어 검색어
    static let search: [String: [String]] = {
        var out = [String: [String]]()
        for line in table.split(separator: "\n") {
            let c = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init); precondition(c.count == 12, "단어표 칸 수: \(line)")
            let tag = c[0] == "+" ? nil : c[0], target = c[1].split(separator: ",").map(String.init)
            for (i, l) in langs.enumerated() { for (j, w) in c[i + 2].split(separator: ",").map(String.init).enumerated() {
                let only = w.hasPrefix("="), text = only ? String(w.dropFirst()) : w
                if j == 0, let tag { names[l, default: [:]][tag] = text }
                let k = norm(text); if let tag, tagOf[k] == nil { tagOf[k] = tag }
                // 영어 단어를 치는 도중과 겹치는 외래어는 검색에서 뺍니다 (독일어 Chor ↔ chord)
                if only || target.contains(k) || Tagger.clashes(k, with: tag) { continue }
                out[k] = (out[k] ?? []) + target.filter { !(out[k] ?? []).contains($0) }
            } }
        }
        return out
    }()
    /// 검색어와 같은 규칙으로 정리: 소문자, 악센트·전각 차이 제거, 기호는 빈칸
    static func norm(_ s: String) -> String {
        s.precomposedStringWithCompatibilityMapping.folding(options: [.diacriticInsensitive, .widthInsensitive], locale: nil).lowercased()
            .map { $0.isLetter || $0.isNumber || $0 == "#" ? String($0) : " " }.joined().split(separator: " ").joined(separator: " ")
    }
    static func label(_ tag: String) -> String { _ = search; return names[L10n.lang.rawValue]?[tag] ?? tag }
}
