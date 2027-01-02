import SwiftUI

enum LegalText {
    static var terms: String {
        switch Localizer.code() {
        case "ja": ja
        case "ko": ko
        case "zh-Hans": zhHans
        case "zh-Hant": zhHant
        case "sv": sv
        case "nb": nb
        case "da": da
        case "fi": fi
        case "is": icelandic
        default: en
        }
    }

    private static let ja = """
    TimeSpinner 利用規約

    この利用規約（以下「本規約」）は、本アプリ「TimeSpinner - Circle Calendar」（以下「本アプリ」）の利用条件を定めるものです。利用者は、本アプリを利用することで本規約に同意したものとみなされます。

    1. 利用
    本アプリは、予定を円で表示し管理するためのアプリです。私的な利用の範囲でご自由にお使いいただけます。

    2. データの保存と同期
    予定とタグは端末の中に保存します。ログインした場合は、同じアカウントの端末間で同期するためにクラウド（Google の Firebase）にも保存します。端末の故障・初期化・アプリの削除・通信の不具合などでデータが失われた場合、運営者は復旧の責任を負いません。

    3. アカウント
    利用者は自分のアカウントを自分で管理します。アカウントを削除すると、クラウドに保存した予定とタグは削除され、元に戻せません。

    4. TimeSpinner Plus
    TimeSpinner Plus の購入と自動更新・解約は App Store の規約に従います。解約は、現在の期間が終わる24時間前までに iPhone の設定から行ってください。

    5. 広告
    TimeSpinner Plus を利用していない場合、本アプリは広告を表示します。

    6. 禁止事項
    本アプリのリバースエンジニアリング、不正な改変、法令または公序良俗に反する目的での利用を禁止します。

    7. 免責
    本アプリは現状有姿で提供されます。運営者は、本アプリの利用または利用できないことから生じた損害について、適用される法令が許す範囲で責任を負いません。

    8. 規約の変更
    運営者は、必要に応じて本規約を変更することがあります。変更後に本アプリを利用した場合、変更後の規約に同意したものとみなされます。

    9. 準拠法
    本規約は日本法に準拠して解釈されます。

    10. お問い合わせ
    support@example.com

    制定日：2026年10月29日
    """

    private static let sv = """
    Tjänstevillkor för TimeSpinner

    Dessa tjänstevillkor (”Villkoren”) reglerar din användning av appen ”TimeSpinner – Cirkelkalender” (”Appen”). Genom att använda Appen godkänner du Villkoren.

    1. Användning
    Appen visar och hanterar dina händelser på ett hjul. Du får använda den fritt för personligt bruk.

    2. Datalagring och synkronisering
    Händelser och taggar lagras på din enhet. Om du loggar in lagras de även i molnet (Google Firebase) för att synkroniseras mellan enheter som är inloggade på samma konto. Utgivaren ansvarar inte för att återskapa data som gått förlorade på grund av fel på enheten, återställning, radering av appen, nätverksproblem eller liknande händelser.

    3. Konto
    Du ansvarar för ditt eget konto. Om kontot raderas tas händelserna och taggarna som lagrats i molnet bort, och detta kan inte ångras.

    4. TimeSpinner Plus
    Köp, automatisk förnyelse och uppsägning av TimeSpinner Plus följer villkoren för App Store. Säg upp i Inställningar på din iPhone minst 24 timmar innan den aktuella perioden tar slut.

    5. Annonser
    Appen visar annonser om du inte har TimeSpinner Plus.

    6. Förbjudet beteende
    Du får inte bakåtkompilera eller manipulera Appen, eller använda den för olagliga ändamål eller i strid med allmän ordning och god sed.

    7. Ansvarsfriskrivning
    Appen tillhandahålls i befintligt skick. I den utsträckning tillämplig lag tillåter ansvarar utgivaren inte för några skador som uppstår genom att du använder, eller inte kan använda, Appen.

    8. Ändringar
    Utgivaren kan vid behov ändra Villkoren. Fortsatt användning efter en ändring innebär att du godkänner de ändrade Villkoren.

    9. Tillämplig lag
    Villkoren regleras av japansk lag.

    10. Kontakt
    support@example.com

    Gäller från: 29 oktober 2026
    """

    private static let nb = """
    Vilkår for bruk av TimeSpinner

    Disse vilkårene for bruk («vilkårene») gjelder din bruk av appen «TimeSpinner – Sirkelkalender» («appen»). Ved å bruke appen godtar du disse vilkårene.

    1. Bruk
    Appen viser og administrerer hendelsene dine på et hjul. Du kan bruke den fritt til personlige formål.

    2. Datalagring og synkronisering
    Hendelser og tagger lagres på enheten din. Hvis du logger inn, lagres de også i skyen (Google Firebase) for å synkroniseres mellom enheter som er logget inn på samme konto. Operatøren er ikke ansvarlig for å gjenopprette data som går tapt på grunn av feil på enheten, tilbakestilling, sletting av appen, nettverksproblemer eller lignende hendelser.

    3. Konto
    Du er selv ansvarlig for kontoen din. Når kontoen slettes, slettes hendelsene og taggene som er lagret i skyen, og dette kan ikke angres.

    4. TimeSpinner Plus
    Kjøp, automatisk fornyelse og oppsigelse av TimeSpinner Plus følger vilkårene for App Store. Si opp i Innstillinger på iPhone minst 24 timer før inneværende periode utløper.

    5. Annonsering
    Appen viser annonser hvis du ikke har TimeSpinner Plus.

    6. Forbudt bruk
    Du kan ikke dekompilere (reverse engineering) eller tukle med appen, eller bruke den til ulovlige formål eller i strid med offentlig orden og god moral.

    7. Ansvarsfraskrivelse
    Appen leveres «som den er». Så langt gjeldende lov tillater det, er operatøren ikke ansvarlig for skader som oppstår ved din bruk av, eller manglende mulighet til å bruke, appen.

    8. Endringer
    Operatøren kan endre disse vilkårene ved behov. Fortsatt bruk etter en endring innebærer at du godtar de reviderte vilkårene.

    9. Lovvalg
    Disse vilkårene er underlagt japansk lov.

    10. Kontakt
    support@example.com

    Gjelder fra: 29. oktober 2026
    """

    private static let da = """
    TimeSpinners servicevilkår

    Disse servicevilkår (“Vilkårene”) gælder for din brug af appen “TimeSpinner - Circle Calendar” (“Appen”). Når du bruger Appen, accepterer du disse Vilkår.

    1. Brug
    Appen viser og håndterer dine begivenheder på et hjul. Du må frit bruge den til personlige formål.

    2. Datalagring og synkronisering
    Begivenheder og tags gemmes på din enhed. Hvis du logger ind, gemmes de også i skyen (Google Firebase), så de kan synkroniseres mellem enheder, der er logget ind på samme konto. Udbyderen er ikke ansvarlig for at gendanne data, der går tabt på grund af fejl på enheden, nulstilling, sletning af appen, netværksproblemer eller lignende hændelser.

    3. Konto
    Du er selv ansvarlig for din konto. Når kontoen slettes, slettes de begivenheder og tags, der er gemt i skyen, og det kan ikke fortrydes.

    4. TimeSpinner Plus
    Køb, automatisk fornyelse og opsigelse af TimeSpinner Plus følger vilkårene for App Store. Opsig i Indstillinger på din iPhone mindst 24 timer før udløbet af den aktuelle periode.

    5. Reklamer
    Appen viser reklamer, hvis du ikke har TimeSpinner Plus.

    6. Forbudte handlinger
    Du må ikke foretage reverse engineering af eller manipulere Appen eller bruge den til ulovlige formål eller i strid med den offentlige orden og god skik.

    7. Ansvarsfraskrivelse
    Appen leveres “som den er”. I det omfang gældende lovgivning tillader det, er udbyderen ikke ansvarlig for skader, der opstår som følge af din brug af Appen eller manglende mulighed for at bruge den.

    8. Ændringer
    Udbyderen kan ændre disse Vilkår efter behov. Fortsat brug efter en ændring betyder, at du accepterer de ændrede Vilkår.

    9. Lovvalg
    Disse Vilkår er underlagt japansk ret.

    10. Kontakt
    support@example.com

    Gældende fra: 29. oktober 2026
    """

    private static let fi = """
    TimeSpinnerin käyttöehdot

    Nämä käyttöehdot (”Ehdot”) koskevat ”TimeSpinner - Circle Calendar” -apin (”Appi”) käyttöä. Käyttämällä Appia hyväksyt nämä Ehdot.

    1. Käyttö
    Appi näyttää tapahtumasi ympyrässä ja auttaa hallitsemaan niitä. Voit käyttää sitä vapaasti henkilökohtaisiin tarkoituksiin.

    2. Tietojen tallennus ja synkronointi
    Tapahtumat ja tagit tallennetaan laitteellesi. Jos kirjaudut sisään, ne tallennetaan myös pilveen (Google Firebase), jotta ne voidaan synkronoida samalle tilille kirjautuneiden laitteiden välillä. Ylläpitäjä ei vastaa sellaisten tietojen palauttamisesta, jotka katoavat laitevian, laitteen nollaamisen, Apin poistamisen, verkko-ongelmien tai vastaavien tapahtumien vuoksi.

    3. Tili
    Olet itse vastuussa tilistäsi. Tilin poistaminen poistaa pilveen tallennetut tapahtumat ja tagit, eikä tätä voi perua.

    4. TimeSpinner Plus
    TimeSpinner Plus -ostoihin, automaattiseen uusiutumiseen ja peruuttamiseen sovelletaan App Storen ehtoja. Peruuta tilaus iPhonen Asetuksissa vähintään 24 tuntia ennen kuluvan jakson päättymistä.

    5. Mainonta
    Appi näyttää mainoksia, jos sinulla ei ole TimeSpinner Plus -versiota.

    6. Kielletty toiminta
    Appia ei saa takaisinmallintaa tai peukaloida eikä käyttää lainvastaisiin tarkoituksiin tai yleisen järjestyksen ja hyvien tapojen vastaisesti.

    7. Vastuuvapauslauseke
    Appi tarjotaan ”sellaisena kuin se on”. Sovellettavan lain sallimissa rajoissa ylläpitäjä ei vastaa mistään vahingoista, jotka aiheutuvat Apin käytöstä tai siitä, että Appia ei voida käyttää.

    8. Muutokset
    Ylläpitäjä voi tarvittaessa muuttaa näitä Ehtoja. Jos jatkat käyttöä muutoksen jälkeen, hyväksyt muutetut Ehdot.

    9. Sovellettava laki
    Näihin Ehtoihin sovelletaan Japanin lakia.

    10. Yhteystiedot
    support@example.com

    Voimaantulopäivä: 29. lokakuuta 2026
    """

    private static let icelandic = """
    Þjónustuskilmálar TimeSpinner

    Þessir þjónustuskilmálar („skilmálarnir“) gilda um notkun þína á forritinu „TimeSpinner - Circle Calendar“ („forritinu“). Með því að nota forritið samþykkir þú skilmálana.

    1. Notkun
    Forritið sýnir og heldur utan um viðburðina þína á hjóli. Þér er frjálst að nota það til einkanota.

    2. Geymsla gagna og samstilling
    Viðburðir og merki eru geymd í tækinu þínu. Ef þú skráir þig inn eru þau einnig geymd í skýinu (Google Firebase) til að samstilla milli tækja sem eru skráð inn á sama reikning. Rekstraraðilinn ber ekki ábyrgð á því að endurheimta gögn sem glatast vegna bilunar í tæki, endurstillingar, eyðingar forritsins, nettruflana eða sambærilegra atvika.

    3. Reikningur
    Þú berð ábyrgð á eigin reikningi. Sé reikningnum eytt er viðburðum og merkjum sem geymd eru í skýinu eytt og ekki er hægt að afturkalla það.

    4. TimeSpinner Plus
    Um kaup, sjálfvirka endurnýjun og uppsögn TimeSpinner Plus gilda skilmálar App Store. Segðu upp í stillingum iPhone (Settings) minnst 24 klukkustundum fyrir lok yfirstandandi tímabils.

    5. Auglýsingar
    Forritið sýnir auglýsingar ef þú ert ekki með TimeSpinner Plus.

    6. Óheimil háttsemi
    Þér er óheimilt að vendismíða eða eiga við forritið, eða nota það í ólögmætum tilgangi eða í andstöðu við allsherjarreglu og gott siðferði.

    7. Fyrirvari
    Forritið er afhent „eins og það er“. Að því marki sem gildandi lög leyfa ber rekstraraðilinn ekki ábyrgð á neinu tjóni sem hlýst af notkun þinni á forritinu eða því að geta ekki notað það.

    8. Breytingar
    Rekstraraðilinn getur breytt skilmálunum eftir þörfum. Áframhaldandi notkun eftir breytingu felur í sér samþykki á breyttum skilmálum.

    9. Gildandi lög
    Um skilmálana gilda japönsk lög.

    10. Hafa samband
    support@example.com

    Gildistaka: 29. október 2026
    """

    private static let en = """
    TimeSpinner Terms of Service

    These Terms of Service (the “Terms”) govern your use of the “TimeSpinner - Circle Calendar” app (the “App”). By using the App, you agree to these Terms.

    1. Use
    The App shows and manages your events on a wheel. You may use it freely for personal purposes.

    2. Data storage and sync
    Events and tags are stored on your device. If you log in, they are also stored in the cloud (Google Firebase) to sync across devices logged in to the same account. The operator is not responsible for restoring data lost due to device failure, reset, app deletion, network problems or similar events.

    3. Account
    You are responsible for your own account. Deleting the account deletes the events and tags stored in the cloud, and this cannot be undone.

    4. TimeSpinner Plus
    Purchases, auto-renewal and cancellation of TimeSpinner Plus follow the App Store terms. Cancel in the iPhone Settings at least 24 hours before the end of the current period.

    5. Advertising
    The App shows ads if you do not have TimeSpinner Plus.

    6. Prohibited conduct
    You may not reverse-engineer or tamper with the App, or use it for any unlawful purpose or in violation of public order and morals.

    7. Disclaimer
    The App is provided “as is.” To the extent permitted by applicable law, the operator is not liable for any damages arising from your use of, or inability to use, the App.

    8. Changes
    The operator may revise these Terms as needed. Continued use after a change constitutes acceptance of the revised Terms.

    9. Governing law
    These Terms are governed by the laws of Japan.

    10. Contact
    support@example.com

    Effective: October 29, 2026
    """

    private static let ko = """
    TimeSpinner 이용약관

    본 이용약관(이하 "본 약관")은 앱 "TimeSpinner - Circle Calendar"(이하 "본 앱")의 이용 조건을 정합니다. 본 앱을 이용하면 본 약관에 동의한 것으로 간주합니다.

    1. 이용
    본 앱은 일정을 원으로 표시하고 관리하는 앱입니다. 개인적인 용도로 자유롭게 이용할 수 있습니다.

    2. 데이터 저장과 동기화
    일정과 태그는 기기에 저장됩니다. 로그인한 경우 같은 계정의 기기 간 동기화를 위해 클라우드(Google Firebase)에도 저장됩니다. 기기 고장·초기화·앱 삭제·통신 문제 등으로 데이터가 손실된 경우 운영자는 복구 책임을 지지 않습니다.

    3. 계정
    이용자는 자신의 계정을 직접 관리합니다. 계정을 삭제하면 클라우드에 저장된 일정과 태그가 삭제되며 되돌릴 수 없습니다.

    4. TimeSpinner Plus
    TimeSpinner Plus의 구매, 자동 갱신, 해지는 App Store 약관을 따릅니다. 해지는 현재 기간이 끝나기 24시간 전까지 iPhone 설정에서 해 주세요.

    5. 광고
    TimeSpinner Plus를 이용하지 않는 경우 본 앱은 광고를 표시합니다.

    6. 금지 사항
    본 앱의 리버스 엔지니어링, 부정한 변경, 법령 또는 공서양속에 반하는 목적의 이용을 금지합니다.

    7. 면책
    본 앱은 현 상태 그대로 제공됩니다. 운영자는 관련 법령이 허용하는 범위에서 본 앱의 이용 또는 이용 불가로 인해 발생한 손해에 대해 책임을 지지 않습니다.

    8. 약관 변경
    운영자는 필요에 따라 본 약관을 변경할 수 있습니다. 변경 후 본 앱을 이용하면 변경된 약관에 동의한 것으로 간주합니다.

    9. 준거법
    본 약관은 일본 법률에 따라 해석됩니다.

    10. 문의
    support@example.com

    제정일: 2026년 10월 29일
    """

    private static let zhHans = """
    TimeSpinner 使用条款

    本使用条款（以下简称“本条款”）规定了“TimeSpinner - Circle Calendar”应用（以下简称“本应用”）的使用条件。使用本应用即视为同意本条款。

    1. 使用
    本应用用于以圆盘显示和管理日程。您可以在个人用途范围内自由使用。

    2. 数据保存与同步
    日程和标签保存在设备中。登录后，为在同一账户的设备之间同步，也会保存到云端（Google Firebase）。因设备故障、重置、删除应用、网络问题等导致数据丢失时，运营者不负责恢复。

    3. 账户
    用户自行管理自己的账户。删除账户后，云端保存的日程和标签将被删除，且无法恢复。

    4. TimeSpinner Plus
    TimeSpinner Plus 的购买、自动续订和取消遵循 App Store 条款。请在当前期间结束前至少 24 小时在 iPhone 设置中取消。

    5. 广告
    未使用 TimeSpinner Plus 时，本应用会显示广告。

    6. 禁止事项
    禁止对本应用进行逆向工程、非法修改，或出于违反法律法规或公序良俗的目的使用本应用。

    7. 免责
    本应用按现状提供。在适用法律允许的范围内，运营者对因使用或无法使用本应用而产生的任何损失不承担责任。

    8. 条款变更
    运营者可根据需要变更本条款。变更后继续使用本应用即视为同意变更后的条款。

    9. 适用法律
    本条款依照日本法律解释。

    10. 联系方式
    support@example.com

    制定日期：2026年10月29日
    """

    private static let zhHant = """
    TimeSpinner 使用條款

    本使用條款（以下簡稱「本條款」）規定「TimeSpinner - Circle Calendar」App（以下簡稱「本 App」）的使用條件。使用本 App 即視為同意本條款。

    1. 使用
    本 App 用於以圓盤顯示和管理行程。您可在個人用途範圍內自由使用。

    2. 資料儲存與同步
    行程和標籤儲存在裝置中。登入後，為在同一帳號的裝置之間同步，也會儲存到雲端（Google Firebase）。因裝置故障、重置、刪除 App、網路問題等導致資料遺失時，營運者不負責復原。

    3. 帳號
    使用者自行管理自己的帳號。刪除帳號後，雲端儲存的行程和標籤將被刪除，且無法復原。

    4. TimeSpinner Plus
    TimeSpinner Plus 的購買、自動續訂和取消遵循 App Store 條款。請在目前期間結束前至少 24 小時於 iPhone 設定中取消。

    5. 廣告
    未使用 TimeSpinner Plus 時，本 App 會顯示廣告。

    6. 禁止事項
    禁止對本 App 進行逆向工程、非法修改，或出於違反法令或公序良俗的目的使用本 App。

    7. 免責
    本 App 依現狀提供。在適用法律允許的範圍內，營運者對因使用或無法使用本 App 而產生的任何損害不負責任。

    8. 條款變更
    營運者可視需要變更本條款。變更後繼續使用本 App 即視為同意變更後的條款。

    9. 準據法
    本條款依日本法律解釋。

    10. 聯絡方式
    support@example.com

    制定日期：2026年10月29日
    """
}

struct LegalDocView: View {
    let title: LocalizedStringKey
    let text: String

    var body: some View {
        ScrollView {
            Text(text)
                .font(.callout)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
