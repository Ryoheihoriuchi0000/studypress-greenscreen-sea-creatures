import XCTest
import StoreKitTest

enum Loc {
    nonisolated(unsafe) static var lang = "ja"
    static var sep: String { lang == "ja" ? "、" : ", " }

    static let table: [String: String] = {
        (try? JSONSerialization.jsonObject(with: Data(tableJSON.utf8)) as? [String: String]) ?? [:]
    }()
    static let tableJSON = #"""
{"%@ / month":"%@ / 月","%@ / year":"%@ / 年","%@ free":"%@無料","%@ free, then %@ / year":"%1$@無料、その後 %2$@ / 年","%@ once":"%@（買い切り）","%@ · %@":"%@ · %@","%lld":"%lld","%lld days":"%lld日間","%lld events":"%lld件","%lld months":"%lldか月","%lld times":"%lld回","%lld weeks":"%lld週間","%lld years":"%lld年間","%lldh":"%lldh","%lldm":"%lldm","/ month":"/ 月","/ year":"/ 年","1 day before":"1日前","1 day before (9:00)":"1日前（9:00）","1 hour before":"1時間前","1 week before":"1週間前","1 week before (9:00)":"1週間前（9:00）","10 minutes before":"10分前","10-minute steps":"10分刻み","15 minutes before":"15分前","2 days before":"2日前","2 days before (9:00)":"2日前（9:00）","2 hours before":"2時間前","30 minutes before":"30分前","5 minutes before":"5分前","A view with a range shows the next period after that time has passed.":"範囲を選んだ円は、その時刻を過ぎてから次の期間を表示します。","About This Setting":"この設定について","Account":"アカウント","Accounts added in the Settings app.":"設定アプリで追加したアカウントが対象です。","Add Event":"予定を追加","Add Side by Side":"並列に追加","Add an Event":"予定の追加","Add an event":"予定の追加","Show events":"予定の表示","The event appears only in the calendars that are on. The calendars that are on at first depend on the view you add the event in.":"オンになっているカレンダーにのみ予定が表示されます。最初にオンになるカレンダーは、予定を追加したカレンダーで決まります。","Add by Overwriting":"上書きで追加","Add the widget":"ウィジェットの追加","Added at the time you release":"離した時刻に追加","After":"回数","Alert":"通知","All":"すべて","All-Day Events Only in Month and Year Views":"月間・年間には終日の予定だけ表示","All-Day Events Only in Monthly and Yearly Views":"月間・年間には終日の予定だけ表示","All-day":"終日","Allow Access in Settings":"設定アプリでアクセスを許可","Already have an account? Log In":"登録済みの方はログイン","An event cannot be moved":"予定を移動できない","An event name stops partway":"予定の名前が途中までしか入力できない","An event’s name does not appear":"予定の名前が表示されない","Another period is shown. Tap Today to come back to today.":"別の期間を表示しています。「今日」をタップすると今日を表示します。","Another period is shown. Tap the button at the top left to come back to today.":"別の期間を表示しています。左上のボタンをタップすると今日を表示します。","App Appearance":"アプリの外観","Appearance":"外観","Appearance & Display":"表示設定","Apple Account":"Apple アカウント","Aqua":"アクア","At least one view stays on.":"すべての期間をオフにすることはできません。","At time of event":"予定の時刻","Automatic":"自動","Automatic follows the light or dark appearance of your device.":"「自動」は端末のライト／ダークモードに連動します。","Average":"平均","Average: %@":"平均：%@","Back":"ひとつ戻る","Background":"背景","Background & Dial Patterns":"背景と文字盤の模様","Background and Dial Colors":"背景と文字盤の色","Beige":"ベージュ","Black":"ブラック","Blue Layers":"ブルーレイヤー","Bordeaux":"ボルドー","Brown":"ブラウン","Brushed Silver":"ヘアラインシルバー","Brushed Steel":"ヘアラインの鉄","Burnt Paper":"焼けた紙","Business Trip":"出張","By Day":"日ごと","By Hour":"時間ごと","By Month":"月ごと","Calendar":"カレンダー","Calendar Import":"カレンダー読み込み","Calendar Integration":"カレンダー連携","Calendars to Show":"表示するカレンダー","Cancel":"キャンセル","Canvas":"キャンバス","Change the Time":"時刻の変更","Change the background and dial colors of the app screen and widgets.":"アプリの画面とウィジェットの背景と文字盤の色を変更できます。","Change the colors":"色の変更","Change the start or end":"開始・終了を変更","Charcoal":"チャコール","Check Show in Month View or Show in Year View in Edit Event. For Calendar Import, turn off All-Day Events Only in Month and Year Views.":"「予定を編集」で「月間に表示」か「年間に表示」にチェックを付けます。カレンダー読み込みの予定は「月間・年間には終日の予定だけ表示」をオフにします。","Check Show in Monthly View or Show in Yearly View in Edit Event. For Calendar Import, turn off All-Day Events Only in Monthly and Yearly Views.":"「予定を編集」で「月間に表示」か「年間に表示」にチェックを付けます。カレンダー読み込みの予定は「月間・年間には終日の予定だけ表示」をオフにします。","Checked: events with a time also appear in Month and Year Views, and the trip and vacation become small.":"チェックあり：時刻のある予定も月間・年間に表示され、旅行や休暇が内側に小さく表示されます。","Checked: events with a time also appear in the Monthly and Yearly views, and the trip and vacation become small.":"チェックあり：時刻のある予定も月間・年間に表示され、旅行や休暇が内側に小さく表示されます。","Choose Calendars to Show":"表示するカレンダーの選択","Choose an Event":"予定を選択","Choose how far to show the next period for each view.":"年間・月間・日間ごとに、次の期間を表示する範囲を選択します。","Choose the colors of ② the background and ③ the dial. Colors other than Automatic are available with TimeSpinner Plus.":"②背景と③文字盤の色を選択します。自動以外の色は TimeSpinner Plus で利用できます。","Choose what happens when an event you add, move, or edit overlaps an existing event. With Show Choices, you choose Add Side by Side or Add by Overwriting each time. With Add Side by Side or Add by Overwriting, that option is used without showing choices. Add by Overwriting replaces the overlapping part with the event you added, moved, or edited, and deletes events that are completely covered.":"この設定では、予定を追加・移動・編集して今ある予定と重なった時の扱いを選べます。「選択肢を出す」では、重なるたびに「並列に追加」か「上書きで追加」かを選べます。「並列に追加」と「上書きで追加」では、選択肢を出さずにその方法で反映します。「上書きで追加」では、重なった部分が追加・移動・編集した予定に入れ替わり、全部が重なった予定は削除されます。","Choose ② year, month or day to see how the time in that period was spent, by total, trend and more.":"②年・月・日を選択すると、その期間の時間の使い方を、予定ごとの合計や推移などで確認できます。","Choose ③ TimeSpinner from the list.":"一覧から③「TimeSpinner」を選択します。","Close":"閉じる","Color":"色","Colors and display settings are not synced. Set them on each device.":"色と表示の設定は同期しません。端末ごとに設定してください。","Colors are different on another device":"別の端末と色が違う","Colors, alerts and Show in Month and Year Views are not written.":"色・通知・「月間・年間に表示」は書き込まれません。","Colors, alerts and Show in Monthly and Yearly Views are not written.":"色・通知・「月間・年間に表示」は書き込まれません。","Colors, alerts, Show in Month View and Show in Year View are not written.":"色・通知・「月間に表示」・「年間に表示」は書き込まれません。","Colors, alerts, Show in Monthly View and Show in Yearly View are not written.":"色・通知・「月間に表示」・「年間に表示」は書き込まれません。","Comes back to today from another period.":"別の期間から今日の表示に戻ります。","Compared with Last Month":"先月との比較","Compared with Last Year":"昨年との比較","Compared with the Previous Day":"前日との比較","Confirm and Delete":"確認して削除","Confirm it’s you before deleting the account.":"アカウントを削除する前に本人確認をします。","Contact Us":"お問い合わせ","Continue":"続ける","Controls":"操作設定","Cordovan":"コードバン","Couldn’t connect. Check your connection and try again.":"接続できませんでした。通信状況を確認して、もう一度お試しください。","Couldn’t delete the data in the cloud. Check your connection and try again.":"クラウドのデータを削除できませんでした。通信状況を確認して、もう一度お試しください。","Couldn’t log in with Apple.":"Apple でログインできませんでした。","Couldn’t restore purchases. Check your connection and try again.":"購入を復元できませんでした。通信状況を確認して、もう一度お試しください。","Couldn’t verify the purchase. Please try again later.":"購入を確認できませんでした。時間をおいてもう一度お試しください。","Cream":"クリーム","Cream Paper":"クリーム紙","Create Account":"新規登録","Create an Account":"アカウントを作成","Create, edit or delete a tag":"タグの作成・編集・削除","Custom":"カスタム","Customize Background and Dial Colors":"背景と文字盤の色のカスタマイズ","Daily":"日間","Dark":"ダーク","Day":"日","Day View":"日間","Day of Month":"日","Days and Average per Day":"日数と1日の平均","Days of Week":"週と曜日","Deadline":"締め切り","Delete":"削除","Delete Account":"アカウントを削除","Delete Account?":"アカウントを削除しますか？","Delete All Events":"すべての予定を削除","Delete All Future Events":"今後のすべての予定を削除","Delete Event":"予定を削除","Delete Tag":"タグを削除","Delete This Event Only":"この予定のみ削除","Delete this event?":"この予定を削除しますか？","Delete “%@”":"「%@」を削除","Dial":"文字盤","Dim Past Days":"過去の期間を灰色表示","Dims the days before today so events from today on stand out.":"年間・月間・日間の円で、過去の期間を灰色で表示します。","Display":"表示","Display settings":"表示の設定","Done":"完了","Down: yesterday":"下：昨日","Drag":"そのまま動かす","Drop a Tag on the Wheel":"タグを円にドロップ","Duration":"所要時間","Each":"毎","Each time you tap ① inside the wheel, it switches in the order Year View, Month View, Day View.":"①円の中をタップするたびに、年間→月間→日間の順に切り替わります。","Each time you tap ① inside the wheel, it switches in the order Yearly, Monthly, Daily.":"①円の中をタップするたびに、年間→月間→日間の順に切り替わります。","Edit":"編集","Edit Event":"予定を編集","Edit Tag":"タグを編集","Edit or Delete a Tag":"タグの編集・削除","Edit or delete an event":"予定の編集・削除","Email":"メールアドレス","End Date":"終了日","End Repeat":"繰り返しの終了","Ends":"終了","Enter a valid email address.":"メールアドレスの形式が正しくありません。","Enter your email address and password, then tap ② Log In. If this is your first time, tap ③ Create Account. ④ You can also log in with Apple.":"メールアドレスとパスワードを入力し、②「ログイン」をタップします。初めての場合は③「アカウントを作成」をタップします。④ Apple でもログインできます。","Event":"イベント","Event List":"予定一覧","Event Names on One Line":"予定の名前を1行で","Event Overlap":"予定を重ねた時","Event and tag names can be up to 20 letters or numbers, or 10 Chinese, Japanese or Korean characters, so that they fit on the wheel.":"円の上に収めるため、予定とタグの名前は漢字・かな・ハングルで10文字、英字・数字で20文字までです。","Event names on the wheel now stay on one line wherever they fit, instead of splitting into two.":"円の中の予定の名前が、1行で入るところは2行に分けずに表示されるようになりました。","Event will occur every %lld days.":"繰り返し: %lld日ごと","Event will occur every %lld months on %@.":"繰り返し: %lldか月ごとの%@","Event will occur every %lld weeks on %@.":"繰り返し: %lld週間ごとの%@","Event will occur every %lld years in %@ on %@.":"繰り返し: %lld年ごとの%@の%@","Event will occur every day.":"繰り返し: 毎日","Event will occur every month on %@.":"繰り返し: 毎月%@","Event will occur every week on %@.":"繰り返し: 毎週 %@","Event will occur every year in %@ on %@.":"繰り返し: 毎年%@の%@","Events":"予定","Events and tags in the cloud are deleted. Events and tags on this device are not deleted.":"クラウドの予定とタグを削除します。この端末の予定とタグは削除されません。","Events and tags on this device are not deleted. Sync stops.":"この端末の予定とタグは削除されません。同期は停止します。","Events appear as wedges. The numbers around the edge are dates and times.":"予定が扇の形で並びます。外側の数字は日付と時刻です。","Events do not appear in Month or Year View":"月間・年間の円に予定が表示されない","Events do not appear in the Monthly or Yearly view":"月間・年間の円に予定が表示されない","Events do not appear on another device":"別の端末に予定が表示されない","Events with a time, such as meals and meetings, become thin lines in Month and Year Views, which makes the calendar look cluttered.":"食事や会議のような時刻のある予定は、月間・年間の円では細い線になり、カレンダーが煩雑に見えてしまいます。","Events with a time, such as meals and meetings, become thin lines in the Monthly and Yearly views, which makes the calendar look cluttered.":"食事や会議のような時刻のある予定は、月間・年間の円では細い線になり、カレンダーが煩雑に見えてしまいます。","Events you edit, add or delete in the TimeSpinner calendar also change in TimeSpinner.":"「TimeSpinner」カレンダーで予定を編集・追加・削除すると、TimeSpinner にも反映されます。","Every %lld days":"%lld日ごと","Every %lld months":"%lldか月ごと","Every %lld weeks":"%lld週間ごと","Every %lld years":"%lld年ごと","Every 2 Weeks":"2週間ごと","Every Day":"毎日","Every Month":"毎月","Every Week":"毎週","Every Weekday":"平日（月〜金）","Every Year":"毎年","Every size shows the wheel, the current time and date at the top left, and the next three events in the other three corners.":"どの大きさも、円と、左上の今の時刻と日付、ほかの三隅の直近の予定3件を表示します。","Exam Prep":"試験対策","Example: Month View turned off":"月間をオフにしたとき","Extra large (tall): also shows the 4th to 13th events in two columns below the wheel.":"縦長の特大：円の下に4件目から13件目の予定を2列で表示します。","Extra large: also shows the 4th to 13th events in two columns on the right.":"特大：右に4件目から13件目の予定を2列で表示します。","Fast Drag":"ファストドラッグ","Fifth":"第5","First":"第1","Forest":"フォレスト","Fourth":"第4","Frequency":"頻度","Gray":"グレー","Handle":"ハンドル","Heatmap":"ヒートマップ","Help":"よくある質問","Hour":"時刻","Hour of Day":"時","Hours":"時間","How to Use":"アプリの使い方","How to Use Widgets":"ウィジェットの使い方","How to add an event with a tag":"タグから予定を追加するには","I want to switch the widget between Year, Month and Day":"ウィジェットの年間・月間・日間カレンダーを切り替えたい","In App":"アプリ内","In Edit Tag, update the default settings (such as the duration and color) used when you add this tag.":"「タグを編集」で、このタグを追加するときのデフォルト設定（時間や色など）を更新します。","In Progress":"進行中","In Settings, tap ① Account under Sync.":"設定の「同期」にある①「アカウント」をタップします。","In Settings, tap ① Background and Dial Colors under Appearance & Display.":"設定画面の「表示設定」にある①「背景と文字盤の色」をタップします。","In Show Next in Passed Time in Settings, choose Off for Year View, or make the range shorter.":"設定の「過ぎた部分に次の期間を表示」で、年間をオフにするか、範囲を短くします。","In the App":"アプリ内","In the grid Year View, today's square already has the date, so the hand does not show it.":"マス目の年間では、今日のマスに日付があるので針には表示しません。","In the grid Yearly view, today's square already has the date, so the hand does not show it.":"マス目の年間では、今日のマスに日付があるので針には表示しません。","In the widget, tapping inside the wheel switches only between the views that are on.":"円の中をタップすると、年間と日間が交互に表示されます。","In views where the range is Until Now, nothing appears in gray. Make the range shorter to show the rest in gray.":"表示範囲が「現在まで」の円は、灰色で表示される部分がありません。範囲を短くすると、残りが灰色で表示されます。","In views where the range is Until Now, nothing is dimmed. Make the range shorter to dim the rest.":"表示範囲が「現在まで」の円は、灰色で表示される部分がありません。範囲を短くすると、残りが灰色で表示されます。","Indigo":"インディゴ","Kraft Paper":"クラフト紙","Language":"言語","Large":"大","Large: shows a bigger wheel and the four corners.":"大：大きな円と四隅を表示します。","Last":"最終","Lavender":"ラベンダー","Lemon":"レモン","Lifetime":"買い切り","Light":"ライト","Lilac":"ライラック","Log In":"ログイン","Log Out":"ログアウト","Log Out?":"ログアウトしますか？","Log in from Sync in Settings to sync events and tags across devices with the same account.":"設定の「同期」からログインすると、同じアカウントの端末間で予定とタグを同期します。","Log in from Sync in Settings to sync events and tags across your devices.":"設定の「同期」からログインすると、端末間で予定とタグが同期します。","Log in with the same account on both devices.":"両方の端末で同じアカウントにログインします。","Log out or delete the account":"ログアウト・アカウントの削除","Long event names now appear in the widget corners without being cut off.":"長い名前の予定も、ウィジェットの四隅に切れずに表示されるようになりました。","Matte Black":"マットブラック","Meal":"食事","Medium":"中","Medium: also shows the 4th to 7th events in a list on the right.":"中：右に4件目から7件目の予定の一覧も表示します。","Meeting":"会議","Mint":"ミント","Minutes":"分","Monday":"月曜日","Month":"月","Month View":"月間","Monthly":"月額","More":"その他","Move an event or change its length":"予定の移動・長さの変更","Move the event":"予定を移動","Move to Another Period":"前後の期間へ移動","Name":"名前","Navy":"ネイビー","Never":"しない","New Event":"新規予定","New Tag":"新規タグ","Next":"次へ","Next Period":"次へ","Next Year":"来年","Next year’s events appear in the year wheel":"年間の円に来年の予定が表示される","Night Glow":"夜の光","No Ads":"広告なし","No events with a time.":"時刻のある予定はありません","No purchases were found for this Apple Account.":"この Apple アカウントでの購入は見つかりませんでした。","No upcoming events.":"次の予定はありません","None":"なし","Not Logged In":"未ログイン","Notes":"メモ","Notice":"お知らせ","Notifications for TimeSpinner are off. Allow them in the Settings app.":"TimeSpinner の通知がオフになっています。設定アプリで許可します。","OK":"OK","Ocean":"オーシャン","Off":"オフ","Off (Monthly as an example): past periods appear in the same colors as the rest.":"オフ（月間の例）：過去の期間もほかと同じ色で表示されます。","Off (Real State)":"なし（素の判定）","Off: events with a time appear only in Day View, so Month View and Year View stay simple.":"オフ：時刻のある予定は日間カレンダーにのみ表示されるので、年間と月間カレンダーがシンプルになります。","Off: events with a time appear only in the Daily view, so the Monthly and Yearly views stay simple.":"オフ：時刻のある予定は日間カレンダーにのみ表示されるので、年間と月間カレンダーがシンプルになります。","Off: events with a time are counted, and the trip and vacation become small.":"オフ：時刻のある予定も表示され、旅行や休暇が内側に小さく表示されます。","Off: one turn of the wheel is one year.":"オフ：円の1周が1年です。","Off: only the events you added in this app appear.":"オフ：このアプリで追加した予定だけが表示されます。","Off: past days look the same as the other days.":"オフ（月間の例）：過去の期間もほかと同じ色で表示されます。","Off: the passed months keep this year’s finished events.":"オフ：過ぎた月には、今年の終わった予定が表示されたままです。","Off: touch and hold a tag, then move your finger onto the wheel.":"オフ：タグを長押ししてからそのまま円の上まで指を持っていきます。","Olive":"オリーブ","On":"オン","On (Monthly as an example): past periods appear in gray.":"オン（月間の例）：過去の期間が灰色で表示されます。","On (through February in this example): January and February show next year’s events.":"オン（この例では2月まで）：1月と2月に来年の予定が表示されます。","On Date":"指定日","On My Device":"この端末","On day of event (9:00)":"当日（9:00）","On the…":"週と曜日…","On: each day of the year is a square, from the inside to the outside week by week.":"オン：1年の毎日が1マスになり、1週間ずつ内側から外側へ並びます。","On: events in the Calendar app on this device also appear on the wheel.":"オン：端末のカレンダーアプリの予定も円に表示されます。","On: events with a time also appear in Month and Year Views, and the trip and vacation become small.":"オン：時刻のある予定も月間・年間に表示され、旅行や休暇が内側に小さく表示されます。","On: events with a time also appear in the Monthly and Yearly views, and the trip and vacation become small.":"オン：時刻のある予定も月間・年間に表示され、旅行や休暇が内側に小さく表示されます。","On: only all-day events appear. Events with a time are read only into Day View, so Month View and Year View stay simple.":"オン：終日の予定だけが表示されます。時刻のある予定は日間カレンダーにのみ読み込まれるので、年間と月間カレンダーがシンプルになります。","On: only all-day events appear. Events with a time are read only into the Daily view, so the Monthly and Yearly views stay simple.":"オン：終日の予定だけが表示されます。時刻のある予定は日間カレンダーにのみ読み込まれるので、年間と月間カレンダーがシンプルになります。","On: the days before today are dimmed.":"オン（月間の例）：過去の期間が灰色で表示されます。","On: without touching and holding, put your finger on a tag and move it onto the wheel.":"オン：タグを長押しせずに、タグの上に指を乗せてそのまま円の上まで指を持っていきます。","One-time":"1回のみ","One-time payment. No renewal.":"1回のお支払い（更新はありません）","Open":"開く","Open Settings":"設定を開く","Other":"その他","Overlaps of 10 minutes or less line up with the edge of the next event.":"10分以内の重なりは、隣の予定の端にそろいます。","Owner":"自分用","Password":"パスワード","Past Events":"過去の予定","Past Exams":"過去問","Past days are not dimmed":"過去の期間が灰色で表示されない","Past periods are not shown in gray":"過去の期間が灰色で表示されない","Peach":"ピーチ","Period":"期間","Pink":"ピンク","Plus State":"Plus の見え方","Previous":"前へ","Privacy Policy":"プライバシーポリシー","Project":"プロジェクト","Purchase Error":"購入エラー","Purple":"パープル","Rate This App":"このアプリを評価","Reads events from the Calendar app on this device.":"端末のカレンダーアプリの予定を読み込みます。","Red":"レッド","Remove the banner and full-screen ads.":"バナー広告と全画面広告を表示しません。","Renews automatically. Cancel anytime.":"自動更新（いつでも解約できます）","Repeat":"繰り返し","Repeat On":"繰り返す日","Replay Tutorial":"チュートリアルをもう一度見る","Restore Purchases":"購入を復元","Restoring…":"復元中…","Sage":"セージ","Sand Layers":"サンドレイヤー","Save":"保存","Save for All Events":"すべての予定を保存","Save for Future Events":"今後の予定も保存","Save for This Event Only":"この予定のみ保存","Second":"第2","Second Alert":"2つ目の通知","See TimeSpinner Plus":"TimeSpinner Plus を見る","See statistics":"統計","See the total time, trend, weekday and hour patterns, and a comparison with the previous period for each event.":"予定ごとの合計時間・推移・曜日と時間帯の傾向・前の期間との比較を確認できます。","Select an event":"予定を選ぶ","Series":"系列","Settings":"設定","Share":"割合","Share by Tag":"タグ別割合","Sharper Widget Patterns":"ウィジェットの模様がくっきり","Short events do not show their name on the wheel. Check them in Event List.":"短い予定は円に名前を表示しません。「予定一覧」で確認できます。","Show Choices":"選択肢を出す","Show Date and Time on the Hand":"針に日付・時刻を表示","Show Next in Passed Time":"過ぎた部分に次の期間を表示","Show Past Periods in Gray":"過去の期間を灰色表示","Show What’s New":"アップデートのお知らせを見る","Show Year as Grid":"年間をマス目で表示","Show as Free":"無料として見る","Show as Plus":"Plus として見る","Show in Month View":"月間に表示","Show in Month and Year Views":"月間・年間に表示","Show in Monthly View":"月間に表示","Show in Monthly and Yearly Views":"月間・年間に表示","Show in Year View":"年間に表示","Show in Yearly View":"年間に表示","Show the Previous Period":"前の期間を重ねる","Show the wheel and your next events on the Home Screen. All sizes from small to extra large.":"ホーム画面に円と直近の予定を表示します。小から特大まで、すべての大きさで使えます。","Shown in Add Event":"「予定を追加」での表示","Shows Calendar app events on the wheel and writes TimeSpinner events to the Calendar app.":"カレンダーアプリの予定を円に表示し、TimeSpinner の予定をカレンダーアプリに書き込みます。","Shows next year's, next month's or tomorrow's events in the passed part of the wheel.":"円の過ぎた部分に、来年・来月・明日の予定を表示します。","Shows past periods in gray on the yearly, monthly and daily wheels.":"年間・月間・日間の円で、過去の期間を灰色で表示します。","Shows the Year View as weekly squares. You can see the date and weekday of every day at a glance.":"年間の円を週ごとのマス目で表示します。日付と曜日がひと目で分かります。","Shows the Yearly view as weekly squares. You can see the date and weekday of every day at a glance.":"年間の円を週ごとのマス目で表示します。日付と曜日がひと目で分かります。","Shows the total time and share for each event.":"予定ごとの合計時間と割合を表示します。","Shows the wheel on the Home Screen.":"ホーム画面に円を表示します。","Shows the year, month or day wheel. Tap inside the wheel to switch.":"年間・月間・日間の円を表示します。円の中（外周の日付以外）をタップすると切り替わります。","Silver":"シルバー","Sizes":"大きさ","Skip":"スキップ","Sky Blue":"スカイブルー","Slate":"スレート","Sleep":"睡眠","Small":"小","Small, Medium, Large, Extra Large":"小・中・大・特大","Small, Medium, Large, Extra Large, Tall":"小・中・大・特大・縦長","Small: the wheel and the four corners.":"小：円と四隅だけを表示します。","Something went wrong. Try again.":"エラーが発生しました。もう一度お試しください。","Start Free Trial (%@)":"無料で試す（%@）","Starts":"開始","Statistics":"統計","Statistics (Yearly, Monthly, Daily)":"統計（年間・月間・日間）","Statistics are available with TimeSpinner Plus.":"統計は TimeSpinner Plus で表示されます。","Stats":"統計","Study":"勉強","Subscribed Calendars":"照会カレンダー","Subscriptions renew automatically unless canceled at least 24 hours before the end of the current period. Payment is charged to your Apple Account. Cancel in Settings.":"サブスクリプションは、現在の期間が終わる24時間前までに解約しない場合、自動で更新されます。お支払いは Apple アカウントに請求されます。解約は設定アプリから行えます。","Sunday":"日曜日","Swipe left or right to choose a size, then tap ④ Add Widget.":"左右にスワイプして大きさを選択し、④「ウィジェットを追加」をタップします。","Swipe left or right. The buttons at the top also switch the view.":"左右にスワイプ。上のボタンでも切り替わります。","Swipe up or down on the wheel.":"円を上下にスワイプします。","Swipe up or down on ② the wheel to move to the next or previous period. Tap ③ the button at the top left to show today.":"②円を上下にスワイプすると、次や前の期間に移動します。左上の③ボタンをタップすると今日を表示します。","Switch View":"表示を切り替える","Switch between year, month and day":"年間・月間・日間の切り替え","Switch the widget between year, month and day":"ウィジェットの年間・月間・日間の切り替え","Switch these under Appearance & Display in Settings.\n① Show Year as Grid: see the date and weekday of every day of the year in squares.\n② Show Date and Time on the Hand: the hand tells today's date or the current time.\n③ Show Next in Passed Time: the passed part shows events up to tomorrow, next month or next year.\n④ Dim Past Days: events from today on stand out.":"設定の「表示設定」で切り替えます。\n①年間をマス目で表示：1年の日付と曜日をマス目で確認できます。\n②針に日付・時刻を表示：今日の日付や今の時刻が針で分かります。\n③過ぎた部分に次の期間を表示：過ぎた部分で、明日・来月・来年の予定まで確認できます。\n④過去の期間を灰色表示：今日から先の予定が目立ちます。","Switch these under Appearance & Display in Settings.\n① Show Year as Grid: see the date and weekday of every day of the year in squares.\n② Show Date and Time on the Hand: the hand tells today's date or the current time.\n③ Show Next in Passed Time: the passed part shows events up to tomorrow, next month or next year.\n④ Show Past Periods in Gray: events from today on stand out.":"設定の「表示設定」で切り替えます。\n①年間をマス目で表示：1年の日付と曜日をマス目で確認できます。\n②針に日付・時刻を表示：今日の日付や今の時刻が針で分かります。\n③過ぎた部分に次の期間を表示：過ぎた部分で、明日・来月・来年の予定まで確認できます。\n④過去の期間を灰色表示：今日から先の予定が目立ちます。","Switching by tapping inside the wheel is now faster.":"円の中を押した時の切り替えが速くなりました。","Sync":"同期","Sync across devices":"端末間で同期する","System":"システム","System follows the language of your device. Languages the app does not support are shown in English.":"「システム」は端末の言語に合わせます。対応していない言語は英語で表示されます。","Tag":"タグ","Tap a tag and choose Edit Tag. To delete it, tap Delete Tag.":"タグをタップして「タグを編集」を選びます。削除する場合は「タグを削除」をタップします。","Tap a tag to open Edit Tag, where you update the default settings (such as the duration and color) used when you add this tag.":"タグをタップすると「タグを編集」が表示され、このタグを追加するときのデフォルト設定（時間や色など）が更新されます。","Tap a tag to open Edit Tag. To delete it, tap Delete Tag.":"タグをタップすると「タグを編集」が表示されます。削除する場合は「タグを削除」をタップします。","Tap a tag, then choose ② Edit Tag.":"タグをタップして、②「タグを編集」を選びます。","Tap inside the wheel":"円の中をタップ","Tap ① Statistics.":"①「統計」をタップします。","Tap ① Yearly, Monthly or Daily at the top to switch. You can also swipe left or right on the wheel.":"上の①年間・月間・日間をタップして切り替えます。円を左右にスワイプしても切り替えられます。","Tap ① an event to open Edit Event.":"①予定をタップすると「予定を編集」が表示されます。","Tap ① the Stats button at the bottom left.":"左下の①統計ボタンをタップします。","Tap ① the button at the bottom right to switch in the order Year View, Month View, Day View.":"①右下のボタンをタップすると、年間→月間→日間の順に切り替わります。","Tap ① the button at the bottom right to switch in the order Yearly, Monthly, Daily.":"①右下のボタンをタップすると、年間→月間→日間の順に切り替わります。","Tap ① ＋ at the bottom right to open Add Event.":"右下の①＋をタップすると「予定を追加」が表示されます。","Tap ① ＋ at the bottom right.":"右下の①＋をタップします。","Tap ② < or > to move to the previous or next period. Tap ③ Today to show today.":"②＜＞で前後の期間に移動します。③「今日」をタップすると今日を表示します。","Tap ② Add Widget.":"②「ウィジェットを追加」をタップします。","Tap ③ an empty part of the wheel to add an event there.":"③予定の無い所をタップすると、そこに予定を追加できます。","Tap ＋ to show your tags.":"＋をタップするとタグが表示されます。","Tapping inside the wheel shows Yearly and Daily in turn.":"円の中をタップすると、年間と日間が交互に表示されます。","Teal":"ティール","Terms of Service":"利用規約","Terms of Use (EULA)":"利用規約（EULA）","The TimeSpinner calendar is deleted from the Calendar app. Events in TimeSpinner are kept.":"カレンダーアプリの「TimeSpinner」カレンダーが削除されます。TimeSpinner の予定は残ります。","The email address or password is incorrect.":"メールアドレスかパスワードが違います。","The event appears in the checked views. It always appears in Day View.":"チェックした円に表示されます。日間にはいつも表示されます。","The event appears in the checked views. It always appears in the Daily view.":"チェックした円に表示されます。日間にはいつも表示されます。","The hand shows today's date (for example, Thu 29) in Year View and the current time (for example, 6:30) in Day View.":"年間では今日の日付（例：29日(木)）、日間では今の時刻（例：6:30）を針に表示します。","The hand shows today's date (for example, Thu 29) in the Yearly view and the current time (for example, 6:30) in the Daily view.":"年間では今日の日付（例：29日(木)）、日間では今の時刻（例：6:30）を針に表示します。","The overlapping part is now replaced with the new event. Events after it no longer shift.":"重なった部分が新しい予定に上書きで入れ替わるようになりました。後ろの予定はずれません。","The part that shows the next period does not appear in gray. Make the range of Show Next in Passed Time shorter to show the rest in gray.":"次の期間を表示している部分は灰色で表示されません。「過ぎた部分に次の期間を表示」の範囲を短くすると、残りが灰色で表示されます。","The part that shows the next period is not dimmed. Make the range of Show Next in Passed Time shorter to dim the rest.":"次の期間を表示している部分は灰色で表示されません。「過ぎた部分に次の期間を表示」の範囲を短くすると、残りが灰色で表示されます。","The passed part of the wheel shows the next day, month or year at the same position.":"円の過ぎた部分に、明日・来月・来年の同じ位置を表示します。","The purchase couldn’t be completed.":"購入を完了できませんでした。","The widget background and dial patterns, and the photo you chose, now look sharp at every widget size.":"ウィジェットの背景と文字盤の模様と、自分で選んだ写真が、どの大きさでもくっきり表示されるようになりました。","The widget is available with TimeSpinner Plus.":"ウィジェットは TimeSpinner Plus で利用できます。","The widget shows a lock":"ウィジェットに鍵が表示される","The widget switches between Year, Month and Day separately from the app. Tap inside the widget's wheel to switch it.":"ウィジェットの年間・月間・日間は、アプリとは別に切り替わります。ウィジェットの円の中をタップすると切り替わります。","Third":"第3","This Year":"今年","This cannot be undone.":"削除した予定は元に戻せません。","This email address is already registered. Log in instead.":"このメールアドレスは登録済みです。ログインしてください。","This is a repeating event.":"繰り返しの予定です。","This overlaps an event.":"予定と重なっています","Through %@":"%@まで","Through Day %lld":"%lld日まで","Time":"時間","TimeSpinner":"TimeSpinner","TimeSpinner Plus":"TimeSpinner Plus","TimeSpinner Plus is active.":"TimeSpinner Plus が有効です。","TimeSpinner events are written to the TimeSpinner calendar in the Calendar app.":"TimeSpinner の予定は、カレンダーアプリの「TimeSpinner」カレンダーに書き込まれます。","Title":"タイトル","To delete it, tap ② Delete Event.":"削除する場合は、②「予定を削除」をタップします。","To delete it, tap ② Delete Tag.":"削除する場合は、②「タグを削除」をタップします。","To delete it, tap ③ Delete Tag.":"削除する場合は、③「タグを削除」をタップします。","Today":"今日","Today does not appear on the wheel":"円に今日が表示されない","Too many attempts. Wait a while and try again.":"試行回数が多すぎます。しばらく待ってから、もう一度お試しください。","Total":"合計","Total: %lld days":"合計：%lld日間","Touch and hold":"長押し","Touch and hold a tag, then drag it onto the wheel to add an event. Tap a tag to choose Add Event or Edit Tag.":"タグを長押しして、そのまま円の上まで動かすと予定が追加されます。タグをタップすると「予定を追加」か「タグを編集」を選べます。","Touch and hold a tag, then drag it onto the wheel to add an event. Tap a tag to edit it.":"タグを長押しして、そのまま円の上まで動かすと予定が追加されます。タグをタップすると「タグを編集」が表示されます。","Touch and hold a tag, then drag it onto the wheel.":"タグを長押しして、そのまま円の上まで動かします。","Touch and hold an empty spot on the Home Screen, then tap ① the edit button at the top left.":"ホーム画面の何も無い所を長押しして、左上の①編集ボタンをタップします。","Touch and hold an event, then drag it to move it. Drag ① a handle to change the time.":"予定を長押しして、指を離さずに動かすと移動します。①ハンドルを指で動かすと時刻を変更します。","Touch and hold the event, then drag without lifting your finger.":"予定を長押しして、指を離さずに動かします。","Touch and hold ② a tag, then drop it on the wheel to add an event at that position.":"②タグを長押しして、そのまま円の上まで動かし、指を離すとその位置に予定が追加されます。","Trend":"期間別推移","Trend by Period":"期間別推移","Trip":"旅行","Turn Off":"オフにする","Turn it on in Controls in Settings to add events without touching and holding a tag: just put your finger on the tag and slide.":"設定の操作設定でオンにすると、タグを長押しせずに、タグの上に指を乗せてスライドするだけで予定を追加できます。","Turn off Show Next in Passed Time in Settings, or make the range that shows the next period shorter.":"設定の「過ぎた部分に次の期間を表示」をオフにするか、次の期間を表示する範囲を短くします。","Turn on Show in Month and Year Views in Edit Event. For Calendar Import, turn off All-Day Events Only in Month and Year Views.":"「予定を編集」で「月間・年間に表示」をオンにします。カレンダー読み込みの予定は「月間・年間には終日の予定だけ表示」をオフにします。","Turn on Show in Monthly and Yearly Views in Edit Event. For Calendar Import, turn off All-Day Events Only in Monthly and Yearly Views.":"「予定を編集」で「月間・年間に表示」をオンにします。カレンダー読み込みの予定は「月間・年間には終日の予定だけ表示」をオフにします。","URL":"URL","Unchecked: events with a time appear only in Day View, so Month View and Year View stay simple.":"チェックなし：時刻のある予定は日間カレンダーにのみ表示されるので、年間と月間カレンダーがシンプルになります。","Unchecked: events with a time appear only in the Daily view, so the Monthly and Yearly views stay simple.":"チェックなし：時刻のある予定は日間カレンダーにのみ表示されるので、年間と月間カレンダーがシンプルになります。","Unit":"区切り","Unlocked":"解放済み","Until %@":"%@まで","Until Now":"現在まで","Up: tomorrow":"上：明日","Upcoming Events":"今後の予定","Use a password with at least 6 characters.":"パスワードは6文字以上にしてください。","Use every feature without ads.":"広告なしで全機能を使えます","Vacation":"休暇","Version":"バージョン","View":"表示","Views to Show":"表示するカレンダー","Views turned off are removed from both the tabs at the top and the widget.":"オフにした期間は、アプリ内とウィジェットに表示されません。","Views turned off do not appear in the tabs at the top or in the widget. At least one view stays on.":"オフにした期間は、上のタブとウィジェットに表示されません。1つは必ず表示します。","Views turned off don’t appear in the app or in the widget.":"オフにした期間は、アプリ内とウィジェットに表示されません。","Vintage Cloth":"古い布","Waiting for approval. Plus unlocks automatically once approved.":"承認待ちです。承認されると Plus が有効になります。","Washi Paper":"和紙","Week Starts On":"週の始まり","Weekday":"平日","Weekday & Hour Heatmap":"曜日&時間帯のヒートマップ","Weekday (day kind)":"平日","Weekend Day":"週末","What’s New":"新しくなりました","Wheel":"円","Wheel Display":"円の表示","When off, events with a time also appear in Month and Year Views, which makes the calendar look cluttered.":"オフにすると、時刻のある予定も月間・年間に表示され、カレンダーが煩雑に見えてしまいます。","When off, events with a time also appear in the Monthly and Yearly views, which makes the calendar look cluttered.":"オフにすると、時刻のある予定も月間・年間に表示され、カレンダーが煩雑に見えてしまいます。","When off, this event appears only in Day View.":"オフにすると、日間だけに表示されます。","When off, this event appears only in the Daily view.":"オフにすると、日間だけに表示されます。","When on, a tag lifts without touching and holding: just put your finger on it and slide. Let go on the wheel to add an event at that position. Scroll the list by moving up and down on the strip at the right.":"オンにすると、タグを長押しせずに、タグの上に指を乗せてスライドするだけで持ち上がり、円の上で指を離すとその位置に予定が追加されます。一覧は右の帯を上下に動かしてスクロールします。","When on, dropping a tag on an event asks whether to add it side by side or cut in. Cut in moves the overlapping events later. When off, the event is added side by side.":"オンのときは、タグを予定の上で離すと、並列に追加か割り込みで追加かを選べます。割り込みで追加すると、重なった予定を後ろへずらします。オフのときは並列に追加します。","When you save an event from ① New Event, a tag with the same name is added.":"①「新規予定」で予定を保存すると、同じ名前のタグが追加されます。","When you turn it off, the TimeSpinner calendar is deleted. Events in TimeSpinner are kept.":"オフにすると「TimeSpinner」カレンダーは削除されます。TimeSpinner の予定は残ります。","Which":"何番目","White":"ホワイト","Widget":"ウィジェット","Widget Text":"ウィジェットの字","Widget sizes and what they show":"ウィジェットの種類と表示内容","With Monthly turned off":"月間をオフにしたとき","With TimeSpinner Plus, events in the Calendar app on this device appear on the wheel.":"TimeSpinner Plus で、端末のカレンダーアプリの予定を円に表示できます。","Wood":"木目","Work":"仕事","Workout":"運動","Write a Review":"レビューを書く","Write to Calendar":"カレンダーアプリに書き込む","Writes TimeSpinner events to the TimeSpinner calendar in the Calendar app.":"TimeSpinner の予定を、カレンダーアプリの「TimeSpinner」カレンダーに書き込みます。","Year":"年","Year View":"年間","Year → Month → Day":"年間→月間→日間","Year, Month and Day":"年間・月間・日間","Yearly":"年額","You can now choose how a tag is added when you drop it on an existing event in Controls in Settings: Show Choices, Add Side by Side, or Cut In.":"今ある予定の上でタグを離した時の追加方法を、操作設定で「選択肢を出す」「並列に追加」「割り込みで追加」から選べるようになりました。","You can now use patterns such as wood, cloth, leather, and paper, or your own image, for the widget background and dial.":"ウィジェットの背景と文字盤に、木目・布・革・紙などの模様と、自分の画像を使えるようになりました。","You can now use the app with your iPad turned sideways. The wheel is on the left and the event list is on the right.":"iPad を横にしても使えるようになりました。円が左、予定一覧が右に並びます。","You can’t turn off all views.":"すべての期間をオフにすることはできません。","Your Photo":"自分の画像","day %lld":"%lld日","iPad in Landscape":"iPad の横向き","the %@ %@":"%@%@","• %@ / month is charged automatically.":"・%@ / 月が自動で請求されます。","• %@ / year is charged automatically.":"・%@ / 年が自動で請求されます。","• %@ is charged once.":"・%@ が1回だけ請求されます。","• Cancel anytime in Subscriptions in the Settings app.":"・解約は設定アプリの「サブスクリプション」からいつでもできます。","• Subscriptions renew automatically. Unless canceled at least 24 hours before the end of the current period, they renew at the same price for the same period.":"・サブスクリプションは自動で更新されます。現在の期間が終わる24時間前までに解約しない場合、同じ料金・同じ期間で更新されます。","• The Lifetime plan is a one-time payment and does not renew.":"・買い切りプランは1回のお支払いで、更新はありません。","① Log Out stops syncing. ② Delete Account deletes the data in the cloud. Events and tags on this device are kept.":"①「ログアウト」で同期を止めます。②「アカウントを削除」でクラウドのデータを削除します。この端末の予定とタグは残ります。","④ The event also appears in the views you check. Events you add in Day View start with Month View and Year View unchecked, and events you add in Month View start with Year View unchecked.":"④チェックした円にも予定が表示されます。日間で追加した予定は月間と年間、月間で追加した予定は年間のチェックが、最初は外れています。","④ The event also appears in the views you check. Events you add in the Daily view start with Monthly and Yearly unchecked, and events you add in the Monthly view start with Yearly unchecked.":"④チェックした円にも予定が表示されます。日間で追加した予定は月間と年間、月間で追加した予定は年間のチェックが、最初は外れています。","④ When on, the event also appears in Month View and Year View. Events with a time that you add in Day View start with it off.":"④オンにすると、月間・年間の円にも表示されます。日間で追加した時刻のある予定は、最初はオフです。","④ When on, the event also appears in the Monthly and Yearly views. Events with a time that you add in the Daily view start with it off.":"④オンにすると、月間・年間の円にも表示されます。日間で追加した時刻のある予定は、最初はオフです。","・%@ / month is charged automatically.":"・%@ / 月が自動で請求されます。","・%@ / year is charged automatically.":"・%@ / 年が自動で請求されます。","・%@ is charged once.":"・%@ が1回だけ請求されます。","・Cancel anytime in Subscriptions in the Settings app.":"・解約は設定アプリの「サブスクリプション」からいつでもできます。","・Subscriptions renew automatically. Unless canceled at least 24 hours before the end of the current period, they renew at the same price for the same period.":"・サブスクリプションは自動で更新されます。現在の期間が終わる24時間前までに解約しない場合、同じ料金・同じ期間で更新されます。","・The Lifetime plan is a one-time payment and does not renew.":"・買い切りプランは1回のお支払いで、更新はありません。","Create a tag":"タグの作成","Edit or delete a tag":"タグの編集・削除","Loading":"読み込み中","Tap a tag, then choose ① Edit Tag.":"タグをタップして、①「タグを編集」を選びます。","When you save an event from New Event, a tag with the same name is added.":"「新規予定」で予定を保存すると、同じ名前のタグが追加されます。","④ The event appears only in the calendars that are on. Events you add in the Daily view start with Monthly and Yearly off, and events you add in the Monthly view start with Yearly off.":"④オンになっているカレンダーにのみ予定が表示されます。日間で追加した予定は月間と年間、月間で追加した予定は年間が、最初はオフになっています。","Watch Design":"時計デザイン","Gold":"ゴールド","Green":"グリーン","Frame":"枠"}
"""#
}

func begins(_ s: String) -> NSPredicate {
    guard ProcessInfo.processInfo.environment["SPIDER_PHRASE"] == "1" else { return NSPredicate(format: "label BEGINSWITH %@", s) }
    let joiner = String(UnicodeScalar(0x2060)!), hard = String(UnicodeScalar(0x00A0)!)
    let pattern = s.map { $0 == " " ? "[ " + hard + "]" : NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: joiner + "?")
    return NSPredicate(format: "label MATCHES %@", "(?s)" + pattern + ".*")
}

func L(_ s: String) -> String {

    guard Loc.lang == "ja" else { return ["Views to Show": "Calendars to Show", "Trend by Period": "Trend"][s] ?? s }
    if let v = Loc.table[s] { return v }
    if s == "," { return "、" }

    if s.hasSuffix(","), !s.hasSuffix(", ") { return L(String(s.dropLast())) + "、" }
    if s.contains(", ") { return s.components(separatedBy: ", ").map { Loc.table[$0] ?? $0 }.joined(separator: Loc.sep) }
    return s
}

class SpiderUITestCase: XCTestCase {
    var app: XCUIApplication!

    var allowSameOccurrence = false

    override func setUp() {
        continueAfterFailure = false
    }

    override func tearDown() {
        if !allowSameOccurrence, let app, app.state == .runningForeground { checkNoSameOccurrence("テストの終わり") }
        super.tearDown()
    }

    func checkNoSameOccurrence(_ when: String, file: StaticString = #filePath, line: UInt = #line) {
        let probe = app.descendants(matching: .any)["uitest.state"]
        guard probe.exists, let data = probe.label.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        for key in ["list", "wheel"] {
            let items = (obj[key] as? [[String: Any]] ?? []).map { "\($0["title"] ?? "") \($0["start"] ?? "")〜\($0["end"] ?? "")" }
            let same = Dictionary(grouping: items, by: { $0 }).filter { $0.value.count > 1 }.keys.sorted()
            XCTAssertTrue(same.isEmpty, "\(when)：\(key == "list" ? "一覧" : "円")に同じ回が2件ある \(same)", file: file, line: line)
        }
    }

    @discardableResult
    func launch(keep: Bool = false, extra: [String] = [], seed: [[String: Any]]? = nil, defaults: [String: Any]? = nil, env: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        for (k, v) in env { app.launchEnvironment[k] = v }
        if let seed { app.launchEnvironment["SPIDER_UITEST_SEED"] = seedJSON(seed) }
        if let defaults { app.launchEnvironment["SPIDER_UITEST_DEFAULTS"] = String(decoding: try! JSONSerialization.data(withJSONObject: defaults), as: UTF8.self) }
        app.launchArguments += ["-SpiderUITest", "YES", "-SpiderLang", Loc.lang]
        if keep { app.launchArguments += ["-SpiderUITestKeep", "YES"] }

        if ProcessInfo.processInfo.environment["SPIDER_PHRASE"] == "1" { app.launchArguments += ["-SpiderPhrase", "YES"] }
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
        self.app = app
        return app
    }
}

final class AppleCalendarReference: XCTestCase {
    func testDumpAppleEventEditor() {
        let cal = XCUIApplication(bundleIdentifier: "com.apple.mobilecal")
        cal.launch()
        XCTAssertTrue(cal.wait(for: .runningForeground, timeout: 10))

        for label in ["Continue", "続ける"] where cal.buttons[label].exists { cal.buttons[label].tap() }
        let add = cal.buttons["Add"].exists ? cal.buttons["Add"] : cal.buttons["追加"]
        XCTAssertTrue(add.waitForExistence(timeout: 5), "＋が見つからない")
        add.tap()
        sleep(2)
        func dump(_ name: String) {

            let lines = cal.debugDescription.split(separator: "\n").filter {
                ($0.contains("label:") || $0.contains("identifier:") || $0.contains("value:")) && !$0.contains("UIKeyboard")
            }
            print("APPLE_DUMP_BEGIN \(name)\n\(lines.joined(separator: "\n"))\nAPPLE_DUMP_END")
        }
        dump("new")

        let dateRow = cal.buttons["date-time-collapsed-button"]
        if dateRow.exists { dateRow.tap(); sleep(1) }
        dump("dateOpen")
        let repeatCell = cal.buttons.matching(NSPredicate(format: "label BEGINSWITH '繰り返し'")).firstMatch
        if repeatCell.exists {
            repeatCell.tap()
            sleep(1)
            dump("repeatMenu")
            let daily = cal.buttons["毎日"].exists ? cal.buttons["毎日"] : cal.staticTexts["毎日"]
            if daily.exists { daily.tap(); sleep(1) }
            dump("afterRepeat")
            let endRepeat = cal.buttons.matching(NSPredicate(format: "label BEGINSWITH '繰り返しの終了'")).firstMatch
            if endRepeat.exists {
                endRepeat.tap()
                sleep(1)
                dump("endRepeatMenu")
            }
        }

        cal.terminate()
    }

    func testDumpAppleCustom() {
        let cal = XCUIApplication(bundleIdentifier: "com.apple.mobilecal")
        cal.launch()
        XCTAssertTrue(cal.wait(for: .runningForeground, timeout: 10))
        func dump(_ name: String) {
            let lines = cal.debugDescription.split(separator: "\n").filter {
                ($0.contains("label:") || $0.contains("identifier:") || $0.contains("value:")) && !$0.contains("UIKeyboard") && !$0.contains("スクロールバー")
                    && !$0.contains("曜日'") && !$0.contains("event-shown")
            }
            print("APPLE_DUMP_BEGIN \(name)\n\(lines.joined(separator: "\n"))\nAPPLE_DUMP_END")
        }
        cal.buttons["add-plus-button"].tap()
        sleep(2)
        cal.buttons["date-time-collapsed-button"].tap()
        sleep(1)
        cal.buttons["repeat-cell"].tap()
        sleep(1)
        cal.buttons["repeat-item:custom"].tap()
        sleep(2)
        dump("custom")
        for (name, label) in [("daily", "毎日"), ("monthly", "毎月"), ("yearly", "毎年"), ("weekly", "毎週")] {
            let freq = cal.buttons.matching(NSPredicate(format: "label BEGINSWITH '頻度'")).firstMatch
            if freq.exists { freq.tap(); sleep(1) }
            let item = cal.buttons[label].firstMatch
            if item.exists { item.tap(); sleep(1) } else { let t = cal.staticTexts[label].firstMatch; if t.exists { t.tap(); sleep(1) } }
            dump("custom_\(name)")
            if name == "monthly" {

                let seg = cal.buttons.allElementsBoundByIndex.first { $0.label.contains("曜日") && $0.frame.minY > 200 }
                seg?.tap(); sleep(1)
                dump("custom_monthly_ordinal")
            }
            if name == "yearly" {
                let sw = cal.switches.firstMatch
                if sw.exists { sw.tap(); sleep(1) }
                dump("custom_yearly_ordinal")
            }
        }
        cal.terminate()
    }

    func testDumpAppleRepeatDeleteAndEdit() {
        let cal = XCUIApplication(bundleIdentifier: "com.apple.mobilecal")
        cal.launch()
        XCTAssertTrue(cal.wait(for: .runningForeground, timeout: 10))
        func dump(_ name: String) {
            let lines = cal.debugDescription.split(separator: "\n").filter {
                ($0.contains("label:") || $0.contains("identifier:")) && !$0.contains("UIKeyboard") && !$0.contains("スクロールバー")
            }
            print("APPLE_DUMP_BEGIN \(name)\n\(lines.joined(separator: "\n"))\nAPPLE_DUMP_END")
        }
        let title = "UITEST繰り返し"
        cal.buttons["add-plus-button"].tap()
        let field = cal.textFields["title-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(title)
        cal.buttons["date-time-collapsed-button"].tap()
        sleep(1)
        cal.buttons["repeat-cell"].tap()
        sleep(1)
        cal.buttons["repeat-item:every-day"].tap()
        sleep(1)
        cal.buttons["完了"].tap()
        sleep(2)

        cal.buttons["today-button"].tap()
        sleep(1)
        let days = cal.buttons.matching(NSPredicate(format: "label CONTAINS '日 ' AND label CONTAINS '曜日'"))
        let todayIndex = (0..<days.count).first { _ in false }
        _ = todayIndex

        cal.swipeLeft()
        sleep(1)
        let shown = cal.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'event-shown:\(title)'")).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 5), "次の日の回が見つからない")
        shown.tap()
        sleep(2)
        dump("detail")

        let del = cal.buttons.matching(NSPredicate(format: "label CONTAINS '削除'")).firstMatch
        if del.exists {
            del.tap()
            sleep(1)
            dump("deleteSheet")
            let cancel = cal.buttons["キャンセル"]
            if cancel.exists { cancel.tap(); sleep(1) }
        }

        let edit = cal.buttons["編集"]
        if edit.exists {
            edit.tap()
            sleep(2)
            dump("editor")
            let f = cal.textFields["title-field"]
            if f.exists { f.tap(); f.typeText("2") }
            cal.buttons["完了"].tap()
            sleep(1)
            dump("saveSheet")
            let cancel = cal.buttons["キャンセル"]
            if cancel.exists { cancel.tap(); sleep(1) }
            if cal.buttons["キャンセル"].exists { cal.buttons["キャンセル"].tap(); sleep(1) }
            dump("afterCancel")
            for label in ["変更内容を破棄", "Discard Changes"] where cal.buttons[label].exists { cal.buttons[label].tap(); sleep(1) }
        }
        cal.terminate()
        Self.cleanUpAppleTestEvents()
    }

    func testCleanUpAppleTestEvents() { Self.cleanUpAppleTestEvents() }

    static func cleanUpAppleTestEvents() {
        let cal = XCUIApplication(bundleIdentifier: "com.apple.mobilecal")
        cal.terminate()
        cal.launch()
        sleep(2)
        for _ in 0..<5 {
            cal.buttons["today-button"].tap()
            sleep(1)
            let first = cal.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'event-shown:UITEST'")).firstMatch
            guard first.exists else { break }
            first.tap()
            sleep(2)
            let d = cal.buttons["delete-event-cell"]
            guard d.waitForExistence(timeout: 3) else { break }
            d.tap()
            sleep(1)
            let future = cal.buttons["delete-all-future-events-alert-button"].firstMatch
            let single = cal.buttons.matching(NSPredicate(format: "label CONTAINS '削除'")).element(boundBy: 1)
            if future.exists { future.tap() } else if single.exists { single.tap() }
            sleep(2)
        }
        cal.buttons["today-button"].tap()
        sleep(1)
        let left = cal.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'event-shown:UITEST'")).count
        print("APPLE_CLEANUP left=\(left)")
        cal.terminate()
    }
}

final class SpiderDump: SpiderUITestCase {
    func dump(_ name: String) {
        let lines = app.debugDescription.split(separator: "\n").filter {
            ($0.contains("label:") || $0.contains("identifier:") || $0.contains("placeholderValue:")) && !$0.contains("UIKeyboard") && !$0.contains("スクロールバー")
        }
        print("SPIDER_DUMP_BEGIN \(name)\n\(lines.joined(separator: "\n"))\nSPIDER_DUMP_END")
    }

    func testDumpScreens() {
        launch()
        sleep(2)
        dump("main")
        app.buttons["Add Event"].tap(); sleep(1); dump("panel")
        app.buttons["New Event"].firstMatch.tap(); sleep(2); dump("newEvent")
        app.swipeUp(); sleep(1); dump("newEventBottom")
        app.buttons["Cancel"].firstMatch.tap(); sleep(1)

        let tag = app.buttons.matching(NSPredicate(format: "label CONTAINS 'd'")).element(boundBy: 0)
        _ = tag
        dump("panelAgain")
        app.buttons["Settings"].tap(); sleep(2); dump("settings1")
        app.swipeUp(); sleep(1); dump("settings2")
        app.swipeUp(); sleep(1); dump("settings3")
        app.swipeUp(); sleep(1); dump("settings4")
    }

    func testDumpStats() {
        launch()
        sleep(2)
        app.buttons["Stats"].tap(); sleep(2); dump("stats")
    }
}

extension SpiderUITestCase {

    func state(file: StaticString = #filePath, line: UInt = #line) -> [String: Any] {
        let probe = app.descendants(matching: .any)["uitest.state"]
        XCTAssertTrue(probe.waitForExistence(timeout: 5), "読み取り用の部品が無い", file: file, line: line)
        guard let data = probe.label.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("読み取り用の中身を読めない", file: file, line: line); return [:]
        }
        return obj
    }
    func events() -> [[String: Any]] { state()["events"] as? [[String: Any]] ?? [] }
    func tags() -> [[String: Any]] { state()["tags"] as? [[String: Any]] ?? [] }
    func wheel() -> [[String: Any]] { state()["wheel"] as? [[String: Any]] ?? [] }
    func list() -> [[String: Any]] { state()["list"] as? [[String: Any]] ?? [] }

    func eventually(_ what: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line, _ check: () -> Bool) {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if check() { return }
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        }
        printScreen("待っても満たされない：\(what)")
        XCTFail("待っても満たされない：\(what)", file: file, line: line)
    }

    func tapIfExists(_ e: XCUIElement, timeout: TimeInterval = 3) -> Bool {
        guard e.waitForExistence(timeout: timeout) else { return false }
        e.tap()
        return true
    }

    func button(_ label: String) -> XCUIElement { app.buttons[L(label)].firstMatch }

    func tagChoiceButton(_ kind: String, timeout: TimeInterval = 10) -> XCUIElement {
        let byId = app.buttons["TagChoice.\(kind)"].firstMatch
        let byLabel = app.buttons[L(kind == "edit" ? "Edit Tag" : "Add Event")].firstMatch
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if byId.exists { return byId }
            if byLabel.exists { return byLabel }
            usleep(300_000)
        } while Date() < end
        return byId
    }

    @discardableResult
    func openTagEditor(_ tag: XCUIElement, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard tapIfExists(tag) else { return false }
        let edit = tagChoiceButton("edit")

        guard edit.waitForExistence(timeout: 10) else { XCTFail("タグを押しても2択が出ない", file: file, line: line); return false }
        edit.tap()
        return true
    }

    func toggle(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let sw = app.switches[L(label)].firstMatch
        for _ in 0..<3 where !(sw.exists && sw.isHittable) { app.swipeUp() }
        XCTAssertTrue(sw.waitForExistence(timeout: 3), "\(label) のスイッチが無い", file: file, line: line)
        let before = sw.value as? String
        sw.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        eventually("\(label) が切り替わる", file: file, line: line) { (sw.value as? String) != before }
    }

    func openPanel() {
        if !app.buttons[L("Close")].exists { button("Add Event").tap() }
        XCTAssertTrue(app.buttons[L("New Event")].waitForExistence(timeout: 5), "追加パネルが開かない")
    }

    func closePanel() {
        if app.buttons[L("Close")].exists { app.buttons[L("Close")].tap() }
        _ = app.buttons[L("New Event")].waitForNonExistence(timeout: 5)
    }

    func seedJSON(_ list: [[String: Any]]) -> String {
        let cal = Calendar.current
        let now = Date()
        let nowMin = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        let fixed = list.map { d -> [String: Any] in
            var d = d
            if let rel = d["fromNow"] as? Int { d["minute"] = nowMin + rel; d.removeValue(forKey: "fromNow") }
            return d
        }
        let data = try! JSONSerialization.data(withJSONObject: fixed)
        return String(decoding: data, as: UTF8.self)
    }

    func printScreen(_ why: String) {
        let lines = app.debugDescription.split(separator: "\n").filter {
            ($0.contains("label:") || $0.contains("identifier:")) && !$0.contains("UIKeyboard") && !$0.contains("uitest.state")
        }
        print("SCREEN_BEGIN \(why)\n\(lines.joined(separator: "\n"))\nSCREEN_END")
    }

    func openNewEvent() {
        openPanel()
        XCTAssertTrue(tapIfExists(button("New Event")), "新規予定が押せない")
        XCTAssertTrue(app.navigationBars[L("New Event")].waitForExistence(timeout: 5), "新規予定の画面が出ない")
    }

    func typeTitle(_ text: String, replace: Bool = false) {
        let field = app.textFields["Title"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        if replace, let old = field.value as? String, !old.isEmpty, old != L("Title") {

            let del = app.keys.matching(NSPredicate(format: "label IN %@", ["delete", "削除", "Delete"])).firstMatch
            if del.waitForExistence(timeout: 2) {
                for _ in 0..<old.count { del.tap() }
            } else {
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
            }
        }

        if text.unicodeScalars.allSatisfy({ (0x3041...0x309F).contains($0.value) }) {
            typeKana(text, closeAfter: true)
        } else {
            field.typeText(text + "\n")
        }
    }

    func typeKana(_ word: String, closeAfter: Bool, file: StaticString = #filePath, line: UInt = #line) {
        for ch in word {
            let key = app.keys[String(ch)].firstMatch
            XCTAssertTrue(key.waitForExistence(timeout: 5), "かなのキー \(ch) が無い", file: file, line: line)

            for _ in 0..<20 where !key.isHittable { usleep(250_000) }
            key.tap()
        }

        let names = ["\n", "改行", "確定", "完了", "Return", "return", "Done", "done"]

        let query = app.keys.matching(NSPredicate(format: "label IN %@ OR identifier IN %@", names, names))
        func returnKey() -> XCUIElement? {
            query.allElementsBoundByIndex.filter { $0.isEnabled }.max { ($0.frame.maxX + $0.frame.maxY) < ($1.frame.maxX + $1.frame.maxY) }
        }
        if !query.firstMatch.waitForExistence(timeout: 3) || returnKey() == nil {
            print("PROBE キーの一覧 \(app.keys.allElementsBoundByIndex.map { "\($0.identifier)|\($0.label)|\($0.isEnabled)" })")
        }
        guard let ret = returnKey() else { return XCTFail("右下のキーが無い", file: file, line: line) }
        ret.tap()
        if closeAfter {
            sleep(1)
            returnKey()?.tap()
        }
    }

    func save() {
        button("Save").tap()
    }

    func pick(_ row: String, _ option: String) {
        let menu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L(row) + Loc.sep.trimmingCharacters(in: .whitespaces))).firstMatch
        for _ in 0..<3 where !(menu.exists && menu.isHittable) { app.swipeUp() }
        XCTAssertTrue(tapIfExists(menu), "\(row) の欄が無い")
        XCTAssertTrue(tapIfExists(app.buttons[L(option)].firstMatch), "\(row) に \(option) が無い")
    }

    func openFromList(_ title: String) {
        if app.buttons[L("Close")].exists {
            app.buttons[L("Close")].tap()

            XCTAssertTrue(app.buttons[L("New Event")].waitForNonExistence(timeout: 5), "追加パネルが閉じない")
        }

        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@", title + Loc.sep.trimmingCharacters(in: .whitespaces), L("In Progress") + Loc.sep + title + Loc.sep.trimmingCharacters(in: .whitespaces)))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5), "一覧に \(title) が無い")
        let row = rows.allElementsBoundByIndex.min { $0.frame.minY < $1.frame.minY }!
        row.tap()
        if !app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5) {
            printScreen("編集画面が出ない")
            XCTFail("編集画面が出ない")
        }
    }

    func createEvent(_ title: String, repeatRule: String? = nil, allDay: Bool = false) {
        openNewEvent()
        typeTitle(title)
        if allDay { toggle("All-day") }
        if let repeatRule { pick("Repeat", repeatRule) }
        save()
        XCTAssertTrue(app.navigationBars[L("New Event")].waitForNonExistence(timeout: 5), "保存しても画面が閉じない")
    }

    func count(_ list: [[String: Any]], title: String) -> Int { list.filter { $0["title"] as? String == title }.count }
}

final class EventTests: SpiderUITestCase {

    func testCreateFromNewEvent() {
        launch()
        createEvent("はな")
        eventually("保存に1件") { count(events(), title: "はな") == 1 }
        eventually("円に出る") { count(wheel(), title: "はな") >= 1 }
        eventually("一覧に出る") { count(list(), title: "はな") == 1 }
        eventually("同じ名前のタグができる") { tags().filter { $0["name"] as? String == "はな" }.count == 1 }
        let tagID = tags().first { $0["name"] as? String == "はな" }?["id"] as? String
        XCTAssertEqual(events().first?["tagID"] as? String, tagID, "作った予定がタグにつながっていない")
        app.terminate()
        launch(keep: true)
        eventually("起動し直しても残る") { count(events(), title: "はな") == 1 }
    }

    func testCancelLeavesNothing() {
        launch()
        openNewEvent()
        typeTitle("かさ")
        button("Cancel").tap()
        sleep(1)
        XCTAssertEqual(events().count, 0)
        XCTAssertEqual(tags().filter { $0["name"] as? String == "かさ" }.count, 0)
    }

    func testEditTitleKeepsOneEvent() {
        launch()
        createEvent("さか")
        openFromList("さか")
        typeTitle("たか", replace: true)
        save()
        eventually("名前が変わって1件") { events().count == 1 && count(events(), title: "たか") == 1 }
        eventually("一覧も新しい名前") { count(list(), title: "たか") == 1 && count(list(), title: "さか") == 0 }
    }

    func testDeleteSingle() {
        launch()
        createEvent("なか")
        openFromList("なか")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(app.alerts.buttons[L("Delete Event")]), "削除の確認が出ない")
        eventually("全部から消える") { events().isEmpty && wheel().isEmpty && list().isEmpty }
    }

    func testAllDay() {
        launch()
        createEvent("やま", allDay: true)
        eventually("終日で1件") { (events().first?["allDay"] as? Bool) == true }
        let e = events()[0]
        let s = (e["start"] as? String) ?? "", en = (e["end"] as? String) ?? ""
        XCTAssertTrue(s.hasSuffix("00:00") && en.hasSuffix("00:00"), "終日の開始と終了が0時でない：\(s) 〜 \(en)")
    }

    func testTitleLimit() {
        launch()
        openNewEvent()

        typeTitle("かさかさかさかさかさか")
        let v = app.textFields["Title"].firstMatch.value as? String ?? ""
        XCTAssertEqual(v, "かさかさかさかさかさ", "名前が20で止まらない：\(v)")
        button("Cancel").tap()
    }

    func testURLAndNotes() {
        launch()
        openNewEvent()
        typeTitle("まさ")
        app.swipeUp()
        let url = app.textFields["URL"].firstMatch
        XCTAssertTrue(url.waitForExistence(timeout: 3))
        url.tap(); url.typeText("example.com")
        let notes = app.textViews.firstMatch
        if notes.exists { notes.tap(); typeKana("さかな", closeAfter: false) }
        save()
        eventually("URL とメモが入る") {
            let e = events().first
            if !(e?["url"] as? String == "example.com" && e?["note"] as? String == "さかな") { print("PROBE 保存された url=\(e?["url"] ?? "nil") note=\(e?["note"] ?? "nil")") }
            return e?["url"] as? String == "example.com" && e?["note"] as? String == "さかな"
        }
    }
}

final class RepeatTests: SpiderUITestCase {

    func testDeleteTodayOnly() {
        launch()
        createEvent("あさ", repeatRule: "Every Day")
        eventually("一覧に出る") { count(list(), title: "あさ") >= 1 }
        let firstStart = list().first { $0["title"] as? String == "あさ" }?["start"] as? String
        openFromList("あさ")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete This Event Only")), "この回だけ削除が無い")
        eventually("今日の回が一覧から消える") { !list().contains { $0["title"] as? String == "あさ" && $0["start"] as? String == firstStart } }
        eventually("今日の回が円から消える") { !wheel().contains { $0["title"] as? String == "あさ" && $0["start"] as? String == firstStart } }
        XCTAssertEqual(events().count, 1, "予定そのものは1件のまま")
        XCTAssertTrue(count(list(), title: "あさ") >= 1, "明日以降の回まで消えた")
    }

    func testDeleteTodayInProgressOnly() {
        launch(seed: ([["title": "あさ", "day": -3, "fromNow": -30, "length": 120, "repeat": "daily", "monthYear": true]]))
        eventually("今日の回が一覧の先頭") { count(list(), title: "あさ") >= 1 }
        let today = list().first { $0["title"] as? String == "あさ" }?["start"] as? String
        openFromList("あさ")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete This Event Only")))
        sleep(2)
        print("PROBE today=\(today ?? "-") events=\(events()) list=\(list().map { $0["start"] ?? "" })")
        eventually("今日の回が一覧から消える") { !list().contains { $0["start"] as? String == today } }
        eventually("今日の回が円から消える") { !wheel().contains { $0["start"] as? String == today } }
        XCTAssertEqual(events().count, 1)
    }

    func testDeleteTodayAllDayOnly() {
        launch(seed: ([["title": "あさ", "day": -3, "length": 1440, "allDay": true, "repeat": "daily"]]))
        eventually("今日の回が一覧に出る") { count(list(), title: "あさ") >= 1 }
        let today = list().first { $0["title"] as? String == "あさ" }?["start"] as? String
        openFromList("あさ")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete This Event Only")))
        eventually("今日の回が一覧から消える") { !list().contains { $0["start"] as? String == today } }
        eventually("今日の回が円から消える") { !wheel().contains { $0["start"] as? String == today } }
    }

    func testDeleteTodayFromWheel() {
        for scale in ["Daily", "Monthly"] {
            launch(seed: [["title": "あさ", "day": -3, "fromNow": -30, "length": 120, "repeat": "daily", "monthYear": true]])
            button(scale).tap()
            sleep(2)
            let todayItem = wheel().first { ($0["start"] as? String ?? "").hasPrefix(todayPrefix()) && $0["title"] as? String == "あさ" }
            XCTAssertNotNil(todayItem, "\(scale)：円に今日の回が無い")
            guard let item = todayItem, let x = item["x"] as? Double, let y = item["y"] as? Double else { continue }
            let today = item["start"] as? String
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
            if !app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5) {

                let pickRow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("あさ"))).firstMatch
                if pickRow.exists { pickRow.tap() }
            }
            XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5), "\(scale)：扇を押しても編集画面が出ない")
            app.swipeUp(); app.swipeUp()
            button("Delete Event").tap()
            XCTAssertTrue(tapIfExists(button("Delete This Event Only")))
            sleep(2)
            print("PROBE \(scale) today=\(today ?? "-") skipped=\(events().first?["skipped"] ?? "-")")
            eventually("\(scale)：今日の回が円から消える") { !wheel().contains { $0["start"] as? String == today } }
            eventually("\(scale)：今日の回が一覧から消える") { !list().contains { $0["start"] as? String == today } }
            app.terminate()
        }
    }

    func testDeleteFutureRemovesDetachedToo() {
        launch(seed: [["title": "あさ", "fromNow": 60, "length": 60, "repeat": "daily", "monthYear": true]])
        eventually("一覧に出る") { count(list(), title: "あさ") >= 2 }

        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("あさ,"))).allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
        rows[1].tap()
        XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5))
        typeTitle("らか", replace: true)
        save()
        XCTAssertTrue(tapIfExists(button("Save for This Event Only")))
        eventually("2件に分かれる") { events().count == 2 && (events().first { $0["title"] as? String == "らか" }?["seriesID"] as? String) != nil }
        openFromList("あさ")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete All Future Events")))
        eventually("分けた回も残らない") { events().isEmpty && list().isEmpty && wheel().isEmpty }
    }

    func testDeleteFutureFromSecond() {
        launch(seed: [["title": "あさ", "fromNow": 60, "length": 60, "repeat": "daily", "monthYear": true]])
        eventually("一覧に出る") { count(list(), title: "あさ") >= 3 }
        let first = list().first?["start"] as? String
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("あさ,"))).allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
        rows[1].tap()
        XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5))
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete All Future Events")))
        eventually("最初の回だけ残る") { list().count == 1 && list().first?["start"] as? String == first }
    }

    func testSaveFutureFromSecond() {
        launch(seed: [["title": "あさ", "fromNow": 60, "length": 60, "repeat": "daily", "monthYear": true]])
        eventually("一覧に出る") { count(list(), title: "あさ") >= 3 }
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("あさ,"))).allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
        rows[1].tap()
        XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5))
        typeTitle("わか", replace: true)
        save()
        XCTAssertTrue(tapIfExists(button("Save for Future Events")))
        eventually("前と後で分かれる") {
            let l = list()
            return l.first?["title"] as? String == "あさ" && l.dropFirst().allSatisfy { $0["title"] as? String == "わか" } && l.count >= 3
        }
        XCTAssertEqual(events().count, 2)
    }

    func testChangeRepeatEndDoesNotDuplicate() {
        let cal = Calendar.current
        let wd = cal.component(.weekday, from: Date())
        let pastMonday = -((wd + 5) % 7)
        for (name, day) in [("さか", pastMonday - 7), ("はな", pastMonday + 7)] {
            launch(seed: [["title": name, "day": day, "minute": 600, "length": 60, "repeat": "weekly", "monthYear": true]])
            openFromList(name)
            pick("End Repeat", "On Date")
            button("Save").tap()
            XCTAssertTrue(tapIfExists(app.buttons[L("Save for Future Events")].firstMatch), "今後の予定も保存が無い")
            XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForNonExistence(timeout: 5), "保存しても閉じない")
            sleep(1)
            let starts = list().filter { $0["title"] as? String == name }.compactMap { $0["start"] as? String }
            let saved = events().map { "\($0["title"] ?? "") \($0["start"] ?? "") 〜\($0["repeatEnd"] ?? "") \($0["repeat"] ?? "")" }
            print("PROBE \(name) 保存=\(saved) 一覧=\(starts)")
            XCTAssertEqual(starts.count, Set(starts).count, "\(name)：同じ回が2件ある \(starts)")
            app.terminate()
        }
    }

    func testEndAfterCount() {
        launch()
        openNewEvent()
        typeTitle("さや")
        pick("Repeat", "Every Day")
        pick("End Repeat", "After")
        let stepper = app.steppers.firstMatch

        for _ in 0..<3 where !stepper.waitForExistence(timeout: 1) { app.swipeUp() }
        if !stepper.waitForExistence(timeout: 3) { printScreen("回数の欄") }
        XCTAssertTrue(stepper.exists, "回数の欄が無い")
        for _ in 0..<7 { stepper.buttons.element(boundBy: 0).tap() }

        let three = L("%lld times").replacingOccurrences(of: "%lld", with: "3")
        XCTAssertTrue(app.staticTexts[three].exists || stepper.label.contains(three), "回数の字が \(three) でない：\(stepper.label)")
        save()
        eventually("3回だけ") { count(list(), title: "さや") == 3 }
        openFromList("さや")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("End Repeat, After"))).firstMatch.waitForExistence(timeout: 3), "開き直すと回数でなくなっている")
    }

    func testDeleteTodayFromWheelWithRollPast() {
        launch(extra: ["-SpiderRoll", "YES"], seed: [["title": "あさ", "day": -3, "fromNow": -30, "length": 120, "repeat": "daily", "monthYear": true]])
        button("Daily").tap()
        sleep(2)
        print("PROBE roll wheel=\(wheel().map { "\($0["start"] ?? "")" })")
        let item = wheel().first { ($0["start"] as? String ?? "").hasPrefix(todayPrefix()) }
        XCTAssertNotNil(item, "円に今日の回が無い")
        guard let item, let x = item["x"] as? Double, let y = item["y"] as? Double else { return }
        let today = item["start"] as? String
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
        if !app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5) {
            printScreen("扇を押した後")
            let pickRow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("あさ"))).firstMatch
            if pickRow.exists { pickRow.tap() }
        }
        XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5))
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete This Event Only")))
        sleep(2)
        print("PROBE roll today=\(today ?? "-") skipped=\(events().first?["skipped"] ?? "-") wheel=\(wheel().map { "\($0["start"] ?? "")" })")
        eventually("今日の回が円から消える") { !wheel().contains { $0["start"] as? String == today } }
    }

    func todayPrefix() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func testDeleteAll() {
        launch()
        createEvent("あさ", repeatRule: "Every Day")
        openFromList("あさ")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(tapIfExists(button("Delete All Future Events")))
        eventually("全部消える") { events().isEmpty && wheel().isEmpty && list().isEmpty }
    }

    func testEditThisOnly() {
        launch()
        createEvent("あさ", repeatRule: "Every Day")
        openFromList("あさ")
        typeTitle("はや", replace: true)
        save()
        XCTAssertTrue(tapIfExists(button("Save for This Event Only")))
        eventually("2件に分かれる") { events().count == 2 && count(events(), title: "はや") == 1 && count(events(), title: "あさ") == 1 }
        let series = events().first { $0["title"] as? String == "あさ" }
        XCTAssertEqual((series?["skipped"] as? [String])?.count, 1, "元の繰り返しにその回の印が無い")
        let once = list().filter { $0["title"] as? String == "はや" }
        XCTAssertEqual(once.count, 1)
        let sameStart = list().filter { $0["start"] as? String == once.first?["start"] as? String }
        XCTAssertEqual(sameStart.count, 1, "同じ時刻に元の回も残っている（二重）")
    }

    func testEditAll() {
        launch()
        createEvent("あさ", repeatRule: "Every Day")
        openFromList("あさ")
        typeTitle("なま", replace: true)
        save()
        XCTAssertTrue(tapIfExists(button("Save for Future Events")))
        eventually("1件で全部新しい名前") { events().count == 1 && count(list(), title: "あさ") == 0 && count(list(), title: "なま") >= 1 }
    }

    func testEndRepeatSetAndChangeLater() {
        launch()
        openNewEvent()
        typeTitle("まや")
        pick("Repeat", "Every Day")
        pick("End Repeat", "On Date")
        save()
        eventually("終了日が入る") { (events().first?["repeatEnd"] as? String) != nil }
        let first = events().first?["repeatEnd"] as? String

        openFromList("まや")
        let dateButton = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", Loc.lang == "ja" ? "/" : ",")).allElementsBoundByIndex.last
        XCTAssertNotNil(dateButton, "終了日を選ぶ欄が無い")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("End Repeat, On Date"))).firstMatch.waitForExistence(timeout: 3), "後から開くと指定日でなくなっている")
        let endDate = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", L("End Date"))).firstMatch
        for _ in 0..<3 where !endDate.waitForExistence(timeout: 1) { app.swipeUp() }
        if !endDate.exists { printScreen("終了日の欄") }
        XCTAssertTrue(endDate.exists, "後から開くと終了日の欄が無い")
        _ = first
    }
}

final class EditMatrixTests: SpiderUITestCase {
    enum Base: String { case single = "単発", past = "過去に始まった毎週の途中の回", future = "これから始まる毎週の最初の回", pastEnd = "過去に始まり終了日がある毎週", futureEnd = "これから始まり終了日がある毎週", detached = "この回だけ分けた回がある毎週" }
    enum Edit: String { case title = "名前", addEnd = "終了日を付ける", changeEnd = "終了日を変える", removeEnd = "終了日を外す", count = "回数で終える", daily = "頻度を毎日に", addThenChange = "終了日を付けてから変える" }
    enum Scope: String { case all = "保存", thisOnly = "この回だけ", future = "今後" }

    private var monday: Int { -((Calendar.current.component(.weekday, from: Date()) + 5) % 7) }
    private let base0 = "さか"

    private func seed(_ base: Base) -> [[String: Any]] {
        var e: [String: Any] = ["title": base0, "minute": 600, "length": 60, "repeat": "weekly", "monthYear": true]
        switch base {
        case .single: e["repeat"] = "none"; e["day"] = 3
        case .past, .detached: e["day"] = monday - 14
        case .future: e["day"] = monday + 7
        case .pastEnd: e["day"] = monday - 14; e["repeatEndDay"] = 40
        case .futureEnd: e["day"] = monday + 7; e["repeatEndDay"] = 40
        }
        return [e]
    }

    private func dates() -> [String] {
        list().filter { ($0["title"] as? String ?? "").hasPrefix(base0) || $0["title"] as? String == "はな" }.compactMap { ($0["start"] as? String)?.prefix(10).description }
    }

    private func saveWith(_ scope: Scope) {

        XCTAssertTrue(tapIfExists(button("Save")), "保存が無い")

        if scope != .all, !app.buttons[L("Save for Future Events")].firstMatch.waitForExistence(timeout: 2),
           app.navigationBars[L("Edit Event")].exists { button("Save").tap() }
        switch scope {
        case .all: break
        case .thisOnly: XCTAssertTrue(tapIfExists(app.buttons[L("Save for This Event Only")].firstMatch), "この回だけ保存が無い")
        case .future:
            let ok = tapIfExists(app.buttons[L("Save for Future Events")].firstMatch)
            if !ok { printScreen("今後の予定も保存が無い") }
            XCTAssertTrue(ok, "今後の予定も保存が無い")
        }
        XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForNonExistence(timeout: 5), "保存しても閉じない")
        sleep(1)
    }

    private func changeEndDate() {

        let pickers = app.buttons.matching(NSPredicate(format: "label IN %@", ["日付ピッカー", "Date Picker"]))
        for _ in 0..<5 where !pickers.firstMatch.exists { app.swipeUp() }
        let picker = pickers.firstMatch
        guard picker.exists else { printScreen("終了日の欄"); return XCTFail("終了日の欄が無い") }
        for _ in 0..<6 where picker.frame.minY < 140 { app.collectionViews.firstMatch.swipeDown(velocity: .slow) }
        for _ in 0..<6 where picker.frame.maxY > app.frame.height - 60 { app.collectionViews.firstMatch.swipeUp(velocity: .slow) }
        let before = picker.value as? String ?? ""
        picker.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let days = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+月[0-9]+日 .*曜日$"))
        XCTAssertTrue(days.firstMatch.waitForExistence(timeout: 3), "終了日のカレンダーが開かない")
        let enabled = days.allElementsBoundByIndex.filter { $0.isEnabled && !$0.isSelected }

        let all = days.allElementsBoundByIndex
        let sel = all.firstIndex { $0.isSelected } ?? 0
        let target = all.indices.contains(sel - 7) && all[sel - 7].isEnabled ? all[sel - 7] : enabled.first
        target?.tap()
        app.buttons["PopoverDismissRegion"].firstMatch.tap()
        sleep(1)
        XCTAssertNotEqual(picker.value as? String ?? "", before, "終了日が変わっていない")
    }

    private func apply(_ edit: Edit) {
        switch edit {
        case .title: typeTitle("はな", replace: true)
        case .addEnd: pick("End Repeat", "On Date")
        case .changeEnd: changeEndDate()
        case .removeEnd: pick("End Repeat", "Never")
        case .count: pick("End Repeat", "After")
        case .daily: pick("Repeat", "Every Day")
        case .addThenChange: pick("End Repeat", "On Date")
        }
    }

    private func run(_ base: Base, _ edit: Edit, _ scope: Scope) {
        XCTContext.runActivity(named: "\(base.rawValue) × \(edit.rawValue) × \(scope.rawValue)") { _ in
            launch(seed: seed(base))
            if base == .detached {

                let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", base0 + Loc.sep.trimmingCharacters(in: .whitespaces))).allElementsBoundByIndex.sorted { $0.frame.minY < $1.frame.minY }
                if rows.count > 1 { rows[1].tap() } else { XCTFail("分ける回が無い") }
                XCTAssertTrue(app.navigationBars[L("Edit Event")].waitForExistence(timeout: 5))
                typeTitle("さかな", replace: true)
                saveWith(.thisOnly)
            }
            let before = dates()
            openFromList(base0)
            apply(edit)
            saveWith(scope)
            if edit == .addThenChange {
                openFromList(base0)
                changeEndDate()
                saveWith(.future)
            }
            let after = dates()
            let saved = events().map { "\($0["title"] ?? "") \($0["start"] ?? "")〜\($0["repeatEnd"] ?? "-") \($0["repeat"] ?? "")" }
            print("PROBE \(base.rawValue)×\(edit.rawValue)×\(scope.rawValue) 保存=\(saved) 前=\(before) 後=\(after)")
            checkNoSameOccurrence("\(base.rawValue)×\(edit.rawValue)×\(scope.rawValue)")

            if edit == .title { XCTAssertEqual(after, before, "\(base.rawValue)×名前×\(scope.rawValue)：回の日付が変わった") }

            if scope == .future, base == .past || base == .pastEnd, edit != .title {
                let heads = events().filter { ($0["start"] as? String ?? "") < (before.first ?? "") }
                XCTAssertEqual(heads.count, 1, "前半の繰り返しが1件でない：\(saved)")
            }
            app.terminate()
        }
    }

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    func testSingle() { run(.single, .title, .all) }
    func testPastSeries() {
        run(.past, .title, .thisOnly); run(.past, .title, .future); run(.past, .addEnd, .future)
        run(.past, .count, .future); run(.past, .daily, .future); run(.past, .addThenChange, .future)
    }
    func testPastSeriesWithEnd() { run(.pastEnd, .changeEnd, .future); run(.pastEnd, .removeEnd, .future) }
    func testFutureSeries() {
        run(.future, .title, .thisOnly); run(.future, .title, .future); run(.future, .addEnd, .future)
        run(.future, .count, .future); run(.future, .daily, .future); run(.future, .addThenChange, .future)
    }
    func testFutureSeriesWithEnd() { run(.futureEnd, .changeEnd, .future); run(.futureEnd, .removeEnd, .future) }
    func testDetachedSeries() { run(.detached, .addEnd, .future); run(.detached, .addThenChange, .future); run(.detached, .daily, .future) }
}

final class CalendarWriteRepeatTests: SpiderUITestCase {
    private var monday: Int { -((Calendar.current.component(.weekday, from: Date()) + 5) % 7) }

    func testChangeRepeatEndWithCalendarWrite() throws {
        #if targetEnvironment(simulator)
        runOnSimulator()
        #else
        throw XCTSkip("カレンダーに書くので、シムでだけ回す")
        #endif
    }

    func testCalendarSideChangesNeedImport() throws {
        #if targetEnvironment(simulator)
        let mine: Set<String> = ["さか", "たか", "はな"]
        for phone in [false, true] {
            for op in ["edit", "delete", "add"] {
                let label = "読み込み\(phone ? "オン" : "オフ")×\(op)"
                launch(extra: ["-SpiderPlus", "YES"], seed: [["title": "さか", "day": 0, "minute": 1380, "length": 50]],
                       defaults: ["calendar.write": true, "calendar.phone": phone])
                sleep(4)
                XCTAssertEqual(state()["calendarTitles"] as? [String] ?? [], ["さか"], "\(label)：書いた後のカレンダー")
                app.terminate()
                let side = ["edit": "edit:さか=たか", "delete": "delete:さか", "add": "add:はな"][op]!
                launch(keep: true, extra: ["-SpiderPlus", "YES", "-SpiderTestCalSide", side])
                sleep(9)
                let titles = events().compactMap { $0["title"] as? String }.filter { mine.contains($0) }.sorted()
                let cal = state()["calendarTitles"] as? [String] ?? []
                print("PROBE 取り込み \(label) 予定=\(titles) カレンダー=\(cal)")
                let want: ([String], [String])
                switch (phone, op) {
                case (false, "add"): want = (["さか"], ["さか", "はな"])
                case (false, _): want = (["さか"], ["さか"])
                case (true, "edit"): want = (["たか"], ["たか"])
                case (true, "delete"): want = ([], [])
                default: want = (["さか", "はな"], ["さか", "はな"])
                }
                XCTAssertEqual(titles, want.0, "\(label)：TimeSpinner の予定")
                XCTAssertEqual(cal, want.1, "\(label)：カレンダーの予定")

                app.terminate()
                launch(keep: true, extra: ["-SpiderTestWriteOff", "YES"])
                sleep(3)
                app.terminate()
            }
        }
        #else
        throw XCTSkip("カレンダーに書くので、シムでだけ回す")
        #endif
    }

    private func runOnSimulator() {
        for (label, startDay, twice) in [("過去に始まった毎週×終了日を付ける", monday - 14, false), ("過去に始まった毎週×付けてから変える", monday - 14, true),
                                         ("これから始まる毎週×終了日を付ける", monday + 7, false)] {

            launch(extra: ["-SpiderPlus", "YES"], seed: [["title": "さか", "day": startDay, "minute": 600, "length": 60, "repeat": "weekly", "monthYear": true]],
                   defaults: ["calendar.write": true, "calendar.phone": true])
            sleep(4)
            print("PROBE \(label) 書いた後 保存=\(events().map { "\($0["title"] ?? "") \($0["start"] ?? "")〜\($0["repeatEnd"] ?? "-") 結び=\($0["calendarLink"] is NSNull ? "無し" : "有り")" })")

            XCTAssertTrue(events().allSatisfy { !($0["calendarLink"] is NSNull) }, "\(label)：カレンダーに書かれていない")
            openFromList("さか")
            pick("End Repeat", "On Date")
            button("Save").tap()
            XCTAssertTrue(tapIfExists(app.buttons[L("Save for Future Events")].firstMatch), "今後の予定も保存が無い")
            sleep(4)
            if twice {
                openFromList("さか")
                pick("End Repeat", "After")
                button("Save").tap()
                XCTAssertTrue(tapIfExists(app.buttons[L("Save for Future Events")].firstMatch), "今後の予定も保存が無い")
                sleep(4)
            }

            app.terminate()
            launch(keep: true, extra: ["-SpiderPlus", "YES"])
            sleep(6)
            let saved = events().map { "\($0["title"] ?? "") \($0["start"] ?? "")〜\($0["repeatEnd"] ?? "-") \($0["repeat"] ?? "")" }
            let starts = list().filter { $0["title"] as? String == "さか" }.compactMap { $0["start"] as? String }
            print("PROBE \(label) 読み戻した後 保存=\(saved) 結び=\(events().map { $0["calendarLink"] is NSNull ? "無し" : "有り" }) 一覧=\(starts)")
            checkNoSameOccurrence(label)
            XCTAssertEqual(starts.count, Set(starts).count, "\(label)：同じ回が2件ある \(starts)")

            app.terminate()
            launch(keep: true, extra: ["-SpiderTestWriteOff", "YES"])
            sleep(3)
            app.terminate()
        }
    }
}

final class WheelTitleShots: SpiderUITestCase {
    private func shoot(_ name: String, seed: [[String: Any]], scale: String) {
        launch(seed: seed)
        sleep(2)
        button(scale).tap()
        sleep(2)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
        app.terminate()
    }
    private func allDay(_ title: String, _ day: Int, _ days: Int = 1) -> [String: Any] {
        ["title": title, "day": day, "length": 1440 * days, "allDay": true, "monthYear": true]
    }
    private func timed(_ title: String, _ minute: Int, _ length: Int) -> [String: Any] {
        ["title": title, "day": 0, "minute": minute, "length": length, "monthYear": false]
    }

    func testShootMonthTitles() {
        shoot("m0_同じ", seed: [-29, -28, -27, -22, -21, -20].map { allDay("バイト", $0) } + [allDay("TOEIC", -16)], scale: "Monthly")
    }

    func testShootPatterns() {
        let oct = Array(-30...0)
        shoot("m1_1日×短い名前×全部の日", seed: oct.map { allDay("バイト", $0) }, scale: "Monthly")
        shoot("m2_1日×長い名前×全部の日", seed: oct.map { allDay("資格試験対策", $0) }, scale: "Monthly")
        shoot("m3_2日×全部の角度", seed: stride(from: -30, through: 0, by: 2).map { allDay("旅行", $0, 2) }, scale: "Monthly")
        shoot("m4_3日×長い名前", seed: stride(from: -30, through: 0, by: 3).map { allDay("基本情報技術者", $0, 3) }, scale: "Monthly")
        shoot("m5_重なり2段", seed: oct.map { allDay("バイト", $0) } + stride(from: -30, through: 0, by: 2).map { allDay("会議", $0) }, scale: "Monthly")
        shoot("d1_1時間×全部の時刻", seed: (0..<24).map { timed("睡眠", $0 * 60, 60) }, scale: "Daily")
        shoot("d2_30分×長い名前", seed: (0..<48).filter { $0 % 2 == 0 }.map { timed("資格試験対策", $0 * 30, 30) }, scale: "Daily")
        shoot("d3_2時間×全部の角度", seed: (0..<12).map { timed("勉強", $0 * 120, 120) }, scale: "Daily")
        shoot("y1_1週間×毎月", seed: (0..<12).map { allDay("合宿", -300 + $0 * 30, 7) }, scale: "Yearly")
    }

    func testShootCompare() {
        let oct = Array(-30...0)
        shoot("m1_1日×短い名前×全部の日", seed: oct.map { allDay("バイト", $0) }, scale: "Monthly")
        shoot("m4_3日×長い名前", seed: stride(from: -30, through: 0, by: 3).map { allDay("基本情報技術者", $0, 3) }, scale: "Monthly")
        shoot("m5_重なり2段", seed: oct.map { allDay("バイト", $0) } + stride(from: -30, through: 0, by: 2).map { allDay("会議", $0) }, scale: "Monthly")
        shoot("d1_1時間×全部の時刻", seed: (0..<24).map { timed("睡眠", $0 * 60, 60) }, scale: "Daily")
        shoot("d4_190度と170度", seed: [timed("睡眠", 0, 760), timed("仕事", 760, 680)], scale: "Daily")
        shoot("d5_170度と190度", seed: [timed("睡眠", 0, 680), timed("仕事", 680, 760)], scale: "Daily")
        shoot("m6_1週間（月間）", seed: stride(from: -28, through: 0, by: 7).map { allDay("合宿", $0, 7) }, scale: "Monthly")
        shoot("d3_2時間×全部の角度", seed: (0..<12).map { timed("勉強", $0 * 120, 120) }, scale: "Daily")
    }

    func testShootWidgets() {
        launch(extra: ["-SpiderShotOpen", "widgets"], seed: Array(-30...0).map { allDay("バイト", $0) } + (0..<24).map { timed("睡眠", $0 * 60, 60) })
        sleep(4)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "widgets"; a.lifetime = .keepAlways; add(a)
    }

    func testShootDemo() {
        launch(extra: ["-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderRoll", "YES"])
        sleep(2)
        for scale in ["Monthly", "Yearly", "Daily"] {
            button(scale).tap()
            sleep(2)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "demo_\(scale)"; a.lifetime = .keepAlways; add(a)
        }
    }

    func testShootRingPattern() {
        let seed: [[String: Any]] = [
            allDay("基本情報技術者", -30, 60), allDay("箱根", -7, 3), allDay("リリース準備", -12, 5), allDay("日本酒の会", -13),
            allDay("健康診断", -26), allDay("ライブ", -23), allDay("年末商戦", -22, 6),
        ]
        shoot("ring_月間", seed: seed, scale: "Monthly")
    }

    func testShootUntitled() {
        launch(seed: [timed("", 600, 120), ["title": "", "day": 1, "minute": 600, "length": 120, "monthYear": false, "fromNow": 0] as [String: Any]].prefix(1).map { $0 } + [timed("勉強", 840, 120)])
        sleep(2)
        button("Daily").tap()
        sleep(2)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "untitled_wheel"; a.lifetime = .keepAlways; add(a)
        openNewEvent()
        sleep(1)
        let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        b.name = "untitled_editor"; b.lifetime = .keepAlways; add(b)
    }

    func testShootEnglishDateRows() {
        Loc.lang = "en"
        defer { Loc.lang = "ja" }
        let now = Calendar.current.startOfDay(for: Date())
        var seed: [[String: Any]] = []
        for (name, m, d) in [("Long", 12, 24), ("Short", 11, 2)] {
            let target = Calendar.current.date(from: DateComponents(year: 2026, month: m, day: d))!
            let day = Calendar.current.dateComponents([.day], from: now, to: target).day!
            seed.append(["title": name, "day": day, "minute": 600, "length": 60, "monthYear": true])
        }
        let app = XCUIApplication()
        app.launchEnvironment["SPIDER_UITEST_SEED"] = seedJSON(seed)
        app.launchArguments += ["-SpiderUITest", "YES", "-SpiderLang", "en"]

        if let size = ProcessInfo.processInfo.environment["SPIDER_UITEST_TEXTSIZE"] { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
        self.app = app
        button("Year View").tap()
        sleep(1)
        for name in ["Long", "Short"] {
            openFromList(name)
            sleep(1)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "en_rows_\(name)"; a.lifetime = .keepAlways; add(a)
            button("Cancel").tap()
            sleep(1)
        }
    }

    func testShootLongNames() {
        let oct = Array(-30...0)
        for (tag, name) in [("全角", "基本情報技術者試験"), ("半角", "Weekly design review")] {
            shoot("L_\(tag)_月間1日", seed: oct.map { allDay(name, $0) }, scale: "Monthly")
            shoot("L_\(tag)_月間3日", seed: stride(from: -30, through: 0, by: 3).map { allDay(name, $0, 3) }, scale: "Monthly")
            shoot("L_\(tag)_月間1週間", seed: stride(from: -28, through: 0, by: 7).map { allDay(name, $0, 7) }, scale: "Monthly")
            shoot("L_\(tag)_日間1時間", seed: (0..<24).map { timed(name, $0 * 60, 60) }, scale: "Daily")
            shoot("L_\(tag)_日間2時間", seed: (0..<12).map { timed(name, $0 * 120, 120) }, scale: "Daily")
            shoot("L_\(tag)_日間190度と170度", seed: [timed(name, 0, 760), timed(name, 760, 680)], scale: "Daily")
            shoot("L_\(tag)_年間1週間", seed: (0..<12).map { allDay(name, -300 + $0 * 30, 7) }, scale: "Yearly")
        }
    }
}

final class SyncEmulatorTests: SpiderUITestCase {
    private var monday: Int { -((Calendar.current.component(.weekday, from: Date()) + 5) % 7) }

    private static let testPassword = "uitest-emulator-1"

    func testChangeRepeatEndWithSync() throws {
        #if targetEnvironment(simulator)
        runOnSimulator()
        #else
        throw XCTSkip("Mac の中の練習用 Firebase につなぐので、シムでだけ回す")
        #endif
    }

    private static let emulatorFlag = ["-SpiderSyncEmulator", "YES"]

    private static let project = "demo-project"
    private let original = "さか", mineTitle = "手元の版", cloudTitle = "クラウドの版"
    private var copySuffix: String { "（競合コピー）" }

    private func http(_ method: String, _ url: String, body: [String: Any]? = nil) -> [String: Any] {
        var req = URLRequest(url: URL(string: url)!)
        req.httpMethod = method
        req.setValue("Bearer owner", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body { req.httpBody = try? JSONSerialization.data(withJSONObject: body) }
        let done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var out: [String: Any] = [:]
        URLSession.shared.dataTask(with: req) { data, _, _ in
            if let data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] { out = obj }
            done.signal()
        }.resume()
        _ = done.wait(timeout: .now() + 15)
        return out
    }

    private func cloudUid(_ email: String) -> String {
        let r = http("POST", "http://localhost:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake",
                     body: ["email": email, "password": Self.testPassword, "returnSecureToken": true])
        return r["localId"] as? String ?? ""
    }

    private func eventsURL(_ uid: String) -> String {
        "http://localhost:8080/v1/projects/\(Self.project)/databases/(default)/documents/users/\(uid)/events"
    }

    private func cloudEvents(_ uid: String) -> [(id: String, body: [String: Any])] {
        let docs = http("GET", eventsURL(uid))["documents"] as? [[String: Any]] ?? []
        return docs.compactMap { doc in
            let f = doc["fields"] as? [String: Any]
            guard (f?["deleted"] as? [String: Any])?["booleanValue"] as? Bool != true,
                  let json = (f?["json"] as? [String: Any])?["stringValue"] as? String,
                  let body = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
                  let id = (doc["name"] as? String)?.split(separator: "/").last else { return nil }
            return (String(id), body)
        }
    }

    private func cloudTitles(_ uid: String) -> [String] {
        cloudEvents(uid).compactMap { $0.body["title"] as? String }.sorted()
    }

    private func writeFromOtherDevice(uid: String, title: String, modified: Date) {
        guard let doc = cloudEvents(uid).first else { XCTFail("クラウドに予定が無い"); return }
        var body = doc.body
        body["title"] = title
        body["modifiedAt"] = modified.timeIntervalSinceReferenceDate
        let json = String(decoding: try! JSONSerialization.data(withJSONObject: body), as: UTF8.self)
        let fields: [String: Any] = ["modified": ["doubleValue": modified.timeIntervalSinceReferenceDate], "json": ["stringValue": json]]
        let r = http("PATCH", eventsURL(uid) + "/\(doc.id)?updateMask.fieldPaths=modified&updateMask.fieldPaths=json", body: ["fields": fields])
        XCTAssertNotNil(r["name"], "クラウドへ書けない \(r)")
    }

    private func startSynced() -> String {

        launch(extra: Self.emulatorFlag + ["-SpiderTestAuth", "signout"])
        sleep(3)
        app.terminate()
        let email = "uitest-\(UUID().uuidString.prefix(8).lowercased())@example.test"
        launch(extra: Self.emulatorFlag + ["-SpiderTestAuth", "signup", "-SpiderTestEmail", email, "-SpiderTestPassword", Self.testPassword],
               seed: [["title": original, "day": 1, "minute": 600, "length": 60, "monthYear": true]])
        let uid = waitForUid(email)
        eventually("予定がクラウドに載る", timeout: 25) { cloudTitles(uid) == [original] }
        sleep(2)
        app.terminate()
        return uid
    }

    private func waitForUid(_ email: String) -> String {
        var uid = ""
        eventually("アカウントができる", timeout: 25) { uid = cloudUid(email); return !uid.isEmpty }
        return uid
    }

    private func rename(_ title: String, after delay: Int = 0) -> [String] {
        ["-SpiderTestRename", title, "-SpiderTestRenameDelay", String(delay)]
    }

    private func localTitles() -> [String] {
        events().compactMap { $0["title"] as? String }.sorted()
    }

    private func signOut() {
        app.terminate()
        launch(keep: true, extra: Self.emulatorFlag + ["-SpiderTestAuth", "signout"])
        sleep(4)
        app.terminate()
    }

    func testConflictLocalLoses() throws {
        #if targetEnvironment(simulator)
        let uid = startSynced()
        launch(keep: true, extra: Self.emulatorFlag + ["-SpiderSyncProbeNoSend", "YES"] + rename(mineTitle, after: 3))
        eventually("手元の名前が変わる", timeout: 15) { localTitles() == [mineTitle] }
        sleep(1)
        app.terminate()
        XCTAssertEqual(cloudTitles(uid), [original], "送らないはずの直しが届いた")
        writeFromOtherDevice(uid: uid, title: cloudTitle, modified: Date())

        launch(keep: true, extra: Self.emulatorFlag)
        let want = [cloudTitle, mineTitle + copySuffix].sorted()
        eventually("手元に両方残る", timeout: 25) { localTitles() == want }
        eventually("クラウドにも両方載る", timeout: 25) { cloudTitles(uid) == want }
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "conflict_local_loses"; a.lifetime = .keepAlways; add(a)

        app.terminate()
        launch(keep: true, extra: Self.emulatorFlag)
        sleep(8)
        XCTAssertEqual(localTitles(), want, "開き直すと控えが増えた")
        XCTAssertEqual(cloudTitles(uid), want, "開き直すとクラウドの控えが増えた")
        signOut()
        #else
        throw XCTSkip("Mac の中の練習用 Firebase につなぐので、シムでだけ回す")
        #endif
    }

    func testConflictCloudLoses() throws {
        #if targetEnvironment(simulator)
        let uid = startSynced()
        let before = Date()
        sleep(1)
        launch(keep: true, extra: Self.emulatorFlag + ["-SpiderSyncProbeNoSend", "YES"] + rename(mineTitle, after: 3))
        eventually("手元の名前が変わる", timeout: 15) { localTitles() == [mineTitle] }
        sleep(1)
        app.terminate()
        writeFromOtherDevice(uid: uid, title: cloudTitle, modified: before)

        launch(keep: true, extra: Self.emulatorFlag)
        let want = [mineTitle, cloudTitle + copySuffix].sorted()
        eventually("手元に両方残る", timeout: 25) { localTitles() == want }
        eventually("クラウドにも両方載る", timeout: 25) { cloudTitles(uid) == want }
        app.terminate()
        launch(keep: true, extra: Self.emulatorFlag)
        sleep(8)
        XCTAssertEqual(localTitles(), want, "開き直すと控えが増えた")
        signOut()
        #else
        throw XCTSkip("Mac の中の練習用 Firebase につなぐので、シムでだけ回す")
        #endif
    }

    func testConflictWhenSending() throws {
        #if targetEnvironment(simulator)
        let uid = startSynced()
        launch(keep: true, extra: Self.emulatorFlag + ["-SpiderSyncProbeNoListen", "YES"] + rename(mineTitle, after: 15))
        eventually("同期が動いている", timeout: 12) { state()["syncing"] as? Bool == true }
        writeFromOtherDevice(uid: uid, title: cloudTitle, modified: Date())
        XCTAssertEqual(localTitles(), [original], "クラウドの版を見てしまった（見張りを止められていない）")
        let want = [mineTitle, cloudTitle + copySuffix].sorted()
        eventually("手元に両方残る", timeout: 25) { localTitles() == want }
        eventually("クラウドにも両方載る", timeout: 25) { cloudTitles(uid) == want }
        signOut()
        #else
        throw XCTSkip("Mac の中の練習用 Firebase につなぐので、シムでだけ回す")
        #endif
    }

    func testHangRecovers() throws {
        #if targetEnvironment(simulator)
        let uid = startSynced()
        launch(keep: true, extra: Self.emulatorFlag + ["-SpiderSyncProbeHang", "YES"] + rename(mineTitle, after: 6))
        eventually("手元の名前が変わる", timeout: 20) { localTitles() == [mineTitle] }
        sleep(8)
        XCTAssertEqual(cloudTitles(uid), [original], "返事を止めたのに届いた（仕掛けが効いていない）")
        eventually("送り直して届く", timeout: 70) { cloudTitles(uid) == [mineTitle] }
        signOut()
        #else
        throw XCTSkip("Mac の中の練習用 Firebase につなぐので、シムでだけ回す")
        #endif
    }

    func testKillUidRestarts() throws {
        #if targetEnvironment(simulator)
        let uid = startSynced()
        launch(keep: true, extra: Self.emulatorFlag + ["-SpiderSyncProbeKillUid", "YES"] + rename(mineTitle, after: 22))
        sleep(8)
        XCTAssertEqual(state()["syncing"] as? Bool, false, "uid を空にできていない（仕掛けが効いていない）")
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()
        eventually("前面に戻ると同期が始まる", timeout: 15) { state()["syncing"] as? Bool == true }
        eventually("直しが届く", timeout: 40) { cloudTitles(uid) == [mineTitle] }
        signOut()
        #else
        throw XCTSkip("Mac の中の練習用 Firebase につなぐので、シムでだけ回す")
        #endif
    }

    func testSyncMergeRules() {
        launch(extra: ["-SpiderSyncMergeCheck", "YES"])
        sleep(2)
        let results = state()["syncCheck"] as? [String]
        print("PROBE 取り込みの決まり 食い違い=\(String(describing: results))")
        XCTAssertEqual(results, [])
    }

    private func runOnSimulator() {
        for (label, startDay) in [("過去に始まった毎週", monday - 14), ("これから始まる毎週", monday + 7)] {
            let email = "uitest-\(UUID().uuidString.prefix(8).lowercased())@example.test"
            launch(extra: ["-SpiderSyncEmulator", "YES", "-SpiderTestAuth", "signup", "-SpiderTestEmail", email, "-SpiderTestPassword", Self.testPassword],
                   seed: [["title": "さか", "day": startDay, "minute": 600, "length": 60, "repeat": "weekly", "monthYear": true]])
            sleep(8)

            eventually("\(label)：同期が動いている", timeout: 15) { state()["syncing"] as? Bool == true }
            openFromList("さか")
            pick("End Repeat", "On Date")
            button("Save").tap()
            XCTAssertTrue(tapIfExists(app.buttons[L("Save for Future Events")].firstMatch), "今後の予定も保存が無い")
            sleep(6)

            openFromList("さか")
            pick("End Repeat", "After")
            button("Save").tap()
            XCTAssertTrue(tapIfExists(app.buttons[L("Save for Future Events")].firstMatch), "今後の予定も保存が無い")
            sleep(6)
            print("PROBE \(label) \(email) 変えた直後 保存=\(events().map { "\($0["start"] ?? "")〜\($0["repeatEnd"] ?? "-")" }) 一覧=\(list().compactMap { $0["start"] as? String })")

            app.terminate()
            launch(keep: true, extra: ["-SpiderSyncEmulator", "YES"])
            sleep(8)
            eventually("\(label)：開き直しても同期が動いている", timeout: 15) { state()["syncing"] as? Bool == true }
            let starts = list().filter { $0["title"] as? String == "さか" }.compactMap { $0["start"] as? String }
            print("PROBE \(label) 読み戻した後 保存=\(events().map { "\($0["start"] ?? "")〜\($0["repeatEnd"] ?? "-")" }) 一覧=\(starts)")
            checkNoSameOccurrence(label)
            XCTAssertEqual(starts.count, Set(starts).count, "\(label)：同じ回が2件ある \(starts)")

            app.terminate()
            launch(keep: true, extra: ["-SpiderSyncEmulator", "YES", "-SpiderTestAuth", "signout"])
            sleep(4)
            app.terminate()
        }
    }
}

final class TagTests: SpiderUITestCase {

    func testTapTagShowsChoices() {
        for fast in ["NO", "YES"] {
            launch(extra: ["-SpiderFastDrag", fast])
            openPanel()
            XCTAssertTrue(tapIfExists(button("Trip")), "ファストドラッグ\(fast)：旅行のタグが無い")
            let edit = tagChoiceButton("edit"), add = tagChoiceButton("add", timeout: 1)
            XCTAssertTrue(edit.waitForExistence(timeout: 10) && add.exists, "ファストドラッグ\(fast)：2択が出ない")
            XCTAssertFalse(app.navigationBars[L("Edit Tag")].exists, "ファストドラッグ\(fast)：押しただけでタグの編集が開いた")
            print("PROBE 2択 ファストドラッグ\(fast) 予定を追加=\(add.label) タグを編集=\(edit.label)")
            edit.tap()
            let bar = app.navigationBars[L("Edit Tag")]
            XCTAssertTrue(bar.waitForExistence(timeout: 5), "ファストドラッグ\(fast)：タグを編集を選んでもタグの編集が開かない")
            button("Cancel").tap()
            XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "ファストドラッグ\(fast)：タグの編集が閉じない")
            sleep(1)
            XCTAssertTrue(tapIfExists(button("Trip")), "ファストドラッグ\(fast)：閉じたあと旅行のタグが無い")
            XCTAssertTrue(add.waitForExistence(timeout: 5), "ファストドラッグ\(fast)：2回目の2択が出ない")
            add.tap()
            let title = app.textFields.matching(NSPredicate(format: "value == %@", L("Trip"))).firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 5), "ファストドラッグ\(fast)：予定を追加を選んでも旅行の新しい予定の画面が開かない")
            XCTAssertEqual(events().count, 0, "ファストドラッグ\(fast)：選んだだけで予定ができた")
            app.terminate()
        }
    }

    func testLongPressTagOnlyLifts() {
        for fast in ["NO", "YES"] {
            launch(extra: ["-SpiderFastDrag", fast])
            openPanel()
            let trip = button("Trip")
            XCTAssertTrue(trip.waitForExistence(timeout: 5), "ファストドラッグ\(fast)：旅行のタグが無い")
            trip.press(forDuration: 1.0)
            sleep(1)
            XCTAssertFalse(app.navigationBars[L("Edit Tag")].exists, "ファストドラッグ\(fast)：長押しでタグの編集が開いた")
            XCTAssertFalse(app.buttons["TagChoice.edit"].exists || app.buttons[L("Edit Tag")].exists, "ファストドラッグ\(fast)：長押しで2択が出た")
            XCTAssertEqual(events().count, 0, "ファストドラッグ\(fast)：長押しして離しただけで予定ができた")
            print("PROBE 長押し ファストドラッグ\(fast) 編集なし・2択なし・予定 \(events().count)件")
            app.terminate()
        }
    }

    func testEditTagHasNoRepeat() {
        launch(extra: ["-SpiderRepeatTag", "YES"])
        openPanel()
        let bar = app.navigationBars[L("Edit Tag")]
        for i in 1...5 {
            XCTAssertTrue(openTagEditor(button("Trip")), "\(i)回目：旅行のタグが無い")
            XCTAssertTrue(bar.waitForExistence(timeout: 5), "\(i)回目：タグの編集が開かない")
            let repeatRow = app.staticTexts[L("Repeat")].exists
                || app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Repeat"))).firstMatch.exists
            XCTAssertFalse(repeatRow, "\(i)回目：繰り返しの欄がある")
            XCTAssertFalse(app.staticTexts[L("End Repeat")].exists, "\(i)回目：繰り返しの終了の欄がある")
            XCTAssertTrue(button("Delete Tag").exists, "\(i)回目：タグを削除が無い")
            if i < 5 {
                button("Cancel").tap()
                XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "\(i)回目：閉じない")
                sleep(1)
                XCTAssertFalse(bar.exists, "\(i)回目：閉じたあとにまた開いた")
                print("PROBE タグの編集 \(i)回目 開いた1回・閉じた1回 繰り返しの欄なし")
            }
        }
        button("Save").tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "保存しても閉じない")
        let tags = state()["tags"] as? [[String: Any]] ?? []
        let trip = tags.first { $0["name"] as? String == L("Trip") }
        print("PROBE 保存した旅行のタグ repeat=\(trip?["repeat"] ?? "")")
        XCTAssertEqual(trip?["repeat"] as? String, "none", "保存しても前の版の繰り返しが残った")
    }

    func testNewTagFromRepeatingEventHasNoRepeat() {
        launch()
        createEvent("やな", repeatRule: "Every Week")
        eventually("同じ名前のタグができる") { (state()["tags"] as? [[String: Any]] ?? []).contains { $0["name"] as? String == "やな" } }
        let tag = (state()["tags"] as? [[String: Any]] ?? []).first { $0["name"] as? String == "やな" }
        let ev = events().first { $0["title"] as? String == "やな" }
        print("PROBE 予定 repeat=\(ev?["repeat"] ?? "") タグ repeat=\(tag?["repeat"] ?? "")")
        XCTAssertEqual(ev?["repeat"] as? String, "weekly", "予定の繰り返しが入っていない")
        XCTAssertEqual(tag?["repeat"] as? String, "none", "予定の繰り返しがタグに写った")
    }

    func testEditTagShot() {
        let lang = ProcessInfo.processInfo.environment["SPIDER_SHOT_LANG"] ?? "ja"

        let names: [String: [String: String]] = [
            "ja": ["Daily": "日間", "Add Event": "予定を追加", "Sleep": "睡眠", "Edit Tag": "タグを編集", "Delete Tag": "タグを削除", "Color": "色"],
            "en": ["Daily": "Daily", "Add Event": "Add Event", "Sleep": "Sleep", "Edit Tag": "Edit Tag", "Delete Tag": "Delete Tag", "Color": "Color"],
            "ko": ["Daily": "일간", "Add Event": "일정 추가", "Sleep": "수면", "Edit Tag": "태그 편집", "Delete Tag": "태그 삭제", "Color": "색상"],
            "zh-Hans": ["Daily": "日视图", "Add Event": "添加日程", "Sleep": "睡眠", "Edit Tag": "编辑标签", "Delete Tag": "删除标签", "Color": "颜色"],
            "zh-Hant": ["Daily": "日檢視", "Add Event": "新增行程", "Sleep": "睡眠", "Edit Tag": "編輯標籤", "Delete Tag": "刪除標籤", "Color": "顏色"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        for (kind, extra) in [("full", [String]()), ("se", ["-SpiderFrameW", "375", "-SpiderFrameH", "647"])] {
            launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderPlus", "YES"] + extra)
            XCTAssertTrue(tapIfExists(app.buttons[n["Daily"]!].firstMatch), "\(kind)：日間のボタンが無い")
            sleep(1)
            XCTAssertTrue(tapIfExists(app.buttons[n["Add Event"]!].firstMatch), "\(kind)：予定を追加が無い")
            sleep(1)
            XCTAssertTrue(openTagEditor(app.buttons[n["Sleep"]!].firstMatch), "\(kind)：睡眠のタグが無い")
            XCTAssertTrue(app.navigationBars[n["Edit Tag"]!].waitForExistence(timeout: 5), "\(kind)：タグの編集が開かない")
            sleep(2)
            let del = app.buttons[n["Delete Tag"]!].firstMatch
            let f = del.frame
            print("PROBE SHOT \(lang) \(kind) delete=\(f.minX),\(f.minY),\(f.maxX),\(f.maxY) window=\(app.windows.firstMatch.frame.width)x\(app.windows.firstMatch.frame.height)")
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "tag_edit_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)

            if kind == "full" {

                let swatches = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND elementType != %d", n["Color"]!, XCUIElement.ElementType.staticText.rawValue))
                let swatch = swatches.element(boundBy: 0)
                XCTAssertTrue(tapIfExists(swatch), "色の選択が無い")
                sleep(1)
                XCTAssertTrue(swatches.element(boundBy: 0).isSelected, "1つ目の色が選ばれていない")
                let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                b.name = "tag_edit_recolor_\(lang)"; b.lifetime = .keepAlways; add(b)
            }
            app.terminate()
        }
    }

    func testTagChoiceShot() {
        let lang = ProcessInfo.processInfo.environment["SPIDER_SHOT_LANG"] ?? "ja"
        let names: [String: [String: String]] = [
            "ja": ["Daily": "日間", "Add Event": "予定を追加", "Sleep": "睡眠"],
            "en": ["Daily": "Daily", "Add Event": "Add Event", "Sleep": "Sleep"],
            "ko": ["Daily": "일간", "Add Event": "일정 추가", "Sleep": "수면"],
            "zh-Hans": ["Daily": "日视图", "Add Event": "添加日程", "Sleep": "睡眠"],
            "zh-Hant": ["Daily": "日檢視", "Add Event": "新增行程", "Sleep": "睡眠"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        for (kind, extra) in [("full", [String]()), ("se", ["-SpiderFrameW", "375", "-SpiderFrameH", "647"])] {
            launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderPlus", "YES"] + extra)
            XCTAssertTrue(tapIfExists(app.buttons[n["Daily"]!].firstMatch), "\(kind)：日間のボタンが無い")
            sleep(1)
            XCTAssertTrue(tapIfExists(app.buttons[n["Add Event"]!].firstMatch), "\(kind)：予定を追加が無い")
            sleep(1)
            XCTAssertTrue(tapIfExists(app.buttons[n["Sleep"]!].firstMatch), "\(kind)：睡眠のタグが無い")
            let edit = tagChoiceButton("edit")
            XCTAssertTrue(edit.exists, "\(kind)：2択が出ない")
            sleep(1)
            let f = edit.frame, a2 = tagChoiceButton("add", timeout: 1).frame
            print("PROBE CHOICE \(lang) \(kind) edit=\(f.minX),\(f.minY),\(f.maxX),\(f.maxY) add=\(a2.minX),\(a2.minY),\(a2.maxX),\(a2.maxY) window=\(app.windows.firstMatch.frame.width)x\(app.windows.firstMatch.frame.height)")
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "tag_choice_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
            app.terminate()
        }
    }

    func testEditEventShot() {
        let lang = ProcessInfo.processInfo.environment["SPIDER_SHOT_LANG"] ?? "ja"
        let names: [String: [String: String]] = [
            "ja": ["Edit Event": "予定を編集", "Delete Event": "予定を削除", "Monthly": "月間"],
            "en": ["Edit Event": "Edit Event", "Delete Event": "Delete Event", "Monthly": "Monthly"],
            "ko": ["Edit Event": "일정 편집", "Delete Event": "일정 삭제", "Monthly": "월간"],
            "zh-Hans": ["Edit Event": "编辑日程", "Delete Event": "删除日程", "Monthly": "月视图"],
            "zh-Hant": ["Edit Event": "編輯行程", "Delete Event": "刪除行程", "Monthly": "月檢視"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        for (kind, extra) in [("full", [String]()), ("se", ["-SpiderFrameW", "375", "-SpiderFrameH", "647"])] {

            let base = ["-AppleLanguages", "(\(lang), ja)", "-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderPlus", "YES"] + extra
            launch(extra: base + ["-SpiderShotOpen", "edit"], defaults: ["scale": "month"])
            XCTAssertTrue(app.navigationBars[n["Edit Event"]!].waitForExistence(timeout: 10), "\(kind)：予定の編集が開かない")
            sleep(2)
            let top = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            top.name = "event_edit_top_\(kind)_\(lang)"; top.lifetime = .keepAlways; add(top)

            let dsw = app.switches["EventShow.day"].firstMatch, ysw = app.switches["EventShow.year"].firstMatch
            for _ in 0..<8 where !(ysw.exists && ysw.frame.maxY < app.frame.height - 140) {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
                sleep(1)
            }
            XCTAssertTrue(dsw.exists && ysw.exists && dsw.frame.minY > 110, "\(kind)：表示のスイッチ3つが1画面に入らない")
            let m = app.switches["EventShow.month"].firstMatch.frame, y = ysw.frame, dd = dsw.frame
            print("PROBE SHOWROWS \(lang) \(kind) day=\(dd.minX),\(dd.minY),\(dd.maxX),\(dd.maxY) month=\(m.minX),\(m.minY),\(m.maxX),\(m.maxY) year=\(y.minX),\(y.minY),\(y.maxX),\(y.maxY)")
            let rows = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            rows.name = "event_edit_rows_\(kind)_\(lang)"; rows.lifetime = .keepAlways; add(rows)
            let del = app.buttons[n["Delete Event"]!].firstMatch
            for _ in 0..<4 where !(del.exists && del.isHittable) { app.swipeUp(); sleep(1) }
            XCTAssertTrue(del.isHittable, "\(kind)：予定を削除まで送れない")
            sleep(1)
            let bottom = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            bottom.name = "event_edit_bottom_\(kind)_\(lang)"; bottom.lifetime = .keepAlways; add(bottom)
            app.terminate()
        }
    }

    func testRenameTagFollowsEvents() {
        launch()
        createEvent("やな")
        eventually("タグができる") { tags().contains { $0["name"] as? String == "やな" } }
        openPanel()
        XCTAssertTrue(openTagEditor(button("やな")))
        XCTAssertTrue(app.navigationBars[L("Edit Tag")].waitForExistence(timeout: 5))
        let name = app.textFields["Name"].firstMatch
        name.tap()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "やな".count))
        typeKana("はら", closeAfter: true)
        save()
        eventually("予定の名前も変わる") { count(events(), title: "はら") == 1 && count(events(), title: "やな") == 0 }
        eventually("一覧も変わる") { count(list(), title: "はら") == 1 }
    }

    func testDeleteTagKeepsEvents() {
        launch()
        createEvent("やな")
        eventually("タグができる") { tags().contains { $0["name"] as? String == "やな" } }
        openDeleteDialog("やな")
        XCTAssertTrue(app.buttons["TagDelete.tag"].isSelected, "タグにチェックが入っていない")
        XCTAssertFalse(app.buttons["TagDelete.future"].isSelected, "今後の予定に最初からチェックが入っている")
        XCTAssertFalse(app.buttons["TagDelete.past"].isSelected, "過去の予定に最初からチェックが入っている")
        app.buttons["TagDelete.delete"].tap()
        eventually("タグが消える") { !tags().contains { $0["name"] as? String == "やな" } }
        XCTAssertEqual(count(events(), title: "やな"), 1)
        XCTAssertTrue(events().first?["tagID"] is NSNull, "消したタグとのつながりが残っている")
    }

    private static let taggedSeed: [[String: Any]] = [
        ["title": "まいにち", "day": -5, "length": 1440, "allDay": true, "repeat": "daily", "monthYear": true, "tag": "month.Trip"],
        ["title": "まえ", "day": -10, "length": 1440, "allDay": true, "monthYear": true, "tag": "month.Trip"],
        ["title": "あと", "day": 10, "length": 1440, "allDay": true, "monthYear": true, "tag": "month.Trip"],
        ["title": "べつ", "day": 10, "length": 1440, "allDay": true, "monthYear": true],
    ]

    private func day(_ offset: Int) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Calendar.current.date(byAdding: .day, value: offset, to: Date())!)
    }

    private func event(_ title: String) -> [String: Any]? { events().first { $0["title"] as? String == title } }

    private func openDeleteDialog(_ name: String) {
        openPanel()
        XCTAssertTrue(openTagEditor(app.buttons[name].firstMatch), "\(name) のタグが無い")
        XCTAssertTrue(app.navigationBars[L("Edit Tag")].waitForExistence(timeout: 5), "タグの編集が開かない")
        app.swipeUp(); app.swipeUp()
        button("Delete Tag").tap()
        XCTAssertTrue(app.buttons["TagDelete.delete"].waitForExistence(timeout: 3), "削除の確認が出ない")
    }

    func testDeleteDialogCounts() {
        launch(seed: Self.taggedSeed)
        openDeleteDialog(L("Trip"))
        let n = { (k: Int) in L("%lld events").replacingOccurrences(of: "%lld", with: "\(k)") }
        XCTAssertTrue(app.buttons["TagDelete.future"].label.contains(n(2)), "今後の件数：\(app.buttons["TagDelete.future"].label)")
        XCTAssertTrue(app.buttons["TagDelete.past"].label.contains(n(2)), "過去の件数：\(app.buttons["TagDelete.past"].label)")
    }

    func testDeleteNeedsSomethingChecked() {
        launch(seed: Self.taggedSeed)
        openDeleteDialog(L("Trip"))
        app.buttons["TagDelete.tag"].tap()
        XCTAssertFalse(app.buttons["TagDelete.delete"].isEnabled, "何も選んでいないのに削除を押せる")
        app.buttons["TagDelete.cancel"].tap()
        XCTAssertFalse(app.buttons["TagDelete.delete"].exists, "キャンセルしても確認が閉じない")
        XCTAssertEqual(events().count, 4)
        XCTAssertTrue(tags().contains { $0["name"] as? String == L("Trip") })
    }

    func testDeleteTagFutureEvents() {
        launch(seed: Self.taggedSeed)
        openDeleteDialog(L("Trip"))
        app.buttons["TagDelete.future"].tap()
        app.buttons["TagDelete.delete"].tap()
        eventually("タグが消える") { !tags().contains { $0["name"] as? String == L("Trip") } }
        eventually("今後の1回が消える") { event("あと") == nil }
        XCTAssertNotNil(event("まえ"), "過去の1回が消えた")
        XCTAssertNotNil(event("べつ"), "タグの無い予定が消えた")
        let daily = event("まいにち")
        XCTAssertEqual((daily?["repeatEnd"] as? String)?.prefix(10), Substring(day(-1)), "繰り返しが昨日で終わっていない：\(String(describing: daily))")
        XCTAssertEqual((daily?["start"] as? String)?.prefix(10), Substring(day(-5)), "繰り返しの始まりが動いた")
        XCTAssertTrue(events().allSatisfy { $0["tagID"] is NSNull }, "消したタグとのつながりが残っている")
    }

    func testDeletePastEventsKeepTag() {
        launch(seed: Self.taggedSeed)
        openDeleteDialog(L("Trip"))
        app.buttons["TagDelete.tag"].tap()
        app.buttons["TagDelete.past"].tap()
        app.buttons["TagDelete.delete"].tap()
        eventually("過去の1回が消える") { event("まえ") == nil }
        XCTAssertNotNil(event("あと"), "今後の1回が消えた")
        let daily = event("まいにち")
        XCTAssertEqual((daily?["start"] as? String)?.prefix(10), Substring(day(0)), "繰り返しが今日から始まっていない：\(String(describing: daily))")
        XCTAssertTrue(daily?["repeatEnd"] is NSNull, "繰り返しに終わりが付いた")
        XCTAssertTrue(tags().contains { $0["name"] as? String == L("Trip") }, "チェックしていないタグが消えた")
        XCTAssertEqual(event("あと")?["tagID"] as? String, tags().first { $0["name"] as? String == L("Trip") }?["id"] as? String, "残したタグとのつながりが外れた")
        XCTAssertTrue(app.navigationBars[L("Edit Tag")].exists, "タグを残したのにタグの編集が閉じた")
    }

    func testDeleteDialogShot() {
        let lang = ProcessInfo.processInfo.environment["SPIDER_SHOT_LANG"] ?? "ja"
        let names: [String: (add: String, trip: String, delete: String)] = [
            "ja": ("予定を追加", "旅行", "タグを削除"), "en": ("Add Event", "Trip", "Delete Tag"), "ko": ("일정 추가", "여행", "태그 삭제"),
            "zh-Hans": ("添加日程", "旅行", "删除标签"), "zh-Hant": ("新增行程", "旅行", "刪除標籤"),
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        launch(seed: Self.taggedSeed)
        app.buttons[n.add].firstMatch.tap()
        XCTAssertTrue(openTagEditor(app.buttons[n.trip].firstMatch), "旅行のタグが無い")
        sleep(1)
        app.swipeUp(); app.swipeUp()
        XCTAssertTrue(tapIfExists(app.buttons[n.delete].firstMatch), "タグを削除が無い")
        XCTAssertTrue(app.buttons["TagDelete.delete"].waitForExistence(timeout: 3), "削除の確認が出ない")
        app.buttons["TagDelete.future"].tap()
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "tag_delete_dialog"; a.lifetime = .keepAlways; add(a)
    }

    func testDeleteTagAllEvents() {
        launch(seed: Self.taggedSeed)
        openDeleteDialog(L("Trip"))
        app.buttons["TagDelete.future"].tap()
        app.buttons["TagDelete.past"].tap()
        app.buttons["TagDelete.delete"].tap()
        eventually("タグの予定が全部消える") { events().map { $0["title"] as? String } == ["べつ"] }
    }
}

final class AppleParityTests: SpiderUITestCase {

    func testRepeatOptions() {
        launch()
        openNewEvent()
        let menu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Repeat,"))).firstMatch
        XCTAssertTrue(tapIfExists(menu))
        for option in ["Never", "Every Day", "Every Weekday", "Every Week", "Every 2 Weeks", "Every Month", "Every Year", "Custom"] {
            XCTAssertTrue(app.buttons[L(option)].firstMatch.waitForExistence(timeout: 2), "繰り返しに \(option) が無い")
        }
    }

    func testEndRepeatOptions() {
        launch()
        openNewEvent()
        pick("Repeat", "Every Day")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("End Repeat,"))).firstMatch
        XCTAssertTrue(tapIfExists(row), "繰り返しの終了が選択肢の欄になっていない")
        for option in ["Never", "On Date", "After"] {
            XCTAssertTrue(app.buttons[L(option)].firstMatch.waitForExistence(timeout: 2), "繰り返しの終了に \(option) が無い")
        }
    }

    func testDeleteRepeatingChoices() {
        launch()
        createEvent("あさ", repeatRule: "Every Day")
        openFromList("あさ")
        app.swipeUp(); app.swipeUp()
        button("Delete Event").tap()
        XCTAssertTrue(button("Delete This Event Only").waitForExistence(timeout: 3))
        XCTAssertTrue(button("Delete All Future Events").exists, "「今後のすべての予定を削除」が無い")
    }

    func testSaveRepeatingChoices() {
        launch()
        createEvent("あさ", repeatRule: "Every Day")
        openFromList("あさ")
        typeTitle("わ", replace: false)
        save()
        XCTAssertTrue(button("Save for This Event Only").waitForExistence(timeout: 3))
        XCTAssertTrue(button("Save for Future Events").exists, "「今後の予定も保存」が無い")
    }
}

final class NavigationTests: SpiderUITestCase {

    func testSwitchScale() {
        launch()
        for (label, scale) in [("Year View", "year"), ("Day View", "day"), ("Month View", "month")] {
            button(label).tap()
            eventually("\(label) に切り替わる") { state()["scale"] as? String == scale }
        }
    }

    func testDayOnlyEventStaysInDay() {
        launch(seed: ([["title": "たな", "fromNow": -30, "length": 120, "monthYear": false]]))
        button("Daily").tap()
        eventually("日間") { state()["scale"] as? String == "day" }
        eventually("日間の円に出る") { count(wheel(), title: "たな") == 1 }
        button("Month View").tap()
        eventually("月間の円には出ない") { state()["scale"] as? String == "month" && count(wheel(), title: "たな") == 0 }
    }

    func testSwipePeriodsAndToday() {
        launch()
        let first = state()["anchor"] as? String
        let wheelArea = app.otherElements.matching(NSPredicate(format: "label MATCHES '^[A-Z][a-z]{2} [0-9]{4}$' OR label MATCHES '^[0-9]{1,2}月 [0-9]{4}年$'")).firstMatch
        XCTAssertTrue(wheelArea.waitForExistence(timeout: 5), "円が見つからない")
        let from = wheelArea.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        let to = wheelArea.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0)
        eventually("次の期間へ動く") { state()["anchor"] as? String != first }
        button("Today").tap()
        eventually("今日の期間へ戻る") { state()["anchor"] as? String == first || (state()["anchor"] as? String ?? "").prefix(7) == (first ?? "").prefix(7) }
    }
}

final class StatsTests: SpiderUITestCase {
    func testOpenSwitchAndClose() {
        launch(extra: ["-SpiderPlus", "YES"])
        createEvent("かわ")
        button("Stats").tap()
        XCTAssertTrue(button("Calendar").waitForExistence(timeout: 5), "統計が開かない")
        for label in ["Year", "Day", "Month"] {
            button(label).tap()
            sleep(1)
            XCTAssertTrue(button(label).isSelected, "統計の \(label) が選ばれない")
        }
        let title = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '2026' OR label CONTAINS '2027' OR label CONTAINS '2025'")).firstMatch.label
        button("Previous").tap()
        sleep(1)
        let prev = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", L("20"))).firstMatch.label
        XCTAssertNotEqual(title, prev, "＜ で期間が変わらない")
        button("Next Period").tap()
        button("Calendar").tap()
        XCTAssertTrue(button("Stats").waitForExistence(timeout: 5), "統計から戻れない")
    }
}

final class SettingsTests: SpiderUITestCase {
    func openSettings() {
        button("Settings").tap()
        XCTAssertTrue(app.navigationBars[L("Settings")].waitForExistence(timeout: 5), "設定が開かない")
    }

    func testOpenEveryRow() {
        launch(extra: ["-SpiderPlus", "YES"])
        openSettings()
        let rows = ["Calendar Integration", "Background and Dial Colors", "Language", "Show Year as Grid, Off",
                    "Show Date and Time on the Hand, Off", "Show Next in Passed Time, Off", "Show Past Periods in Gray", "Views to Show", "How to Use", "How to Use Widgets"]
        for (i, row) in rows.enumerated() {

            if i > 0 {
                button("Done").tap()
                _ = app.navigationBars[L("Settings")].waitForNonExistence(timeout: 5)
                openSettings()
            }

            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L(row))).firstMatch
            let list = app.collectionViews.firstMatch
            for _ in 0..<10 where !(b.exists && b.isHittable) { list.swipeUp(velocity: .slow) }
            XCTAssertTrue(b.waitForExistence(timeout: 3), "設定に \(row) が無い")
            for _ in 0..<3 where !b.isHittable { app.swipeUp() }

            for _ in 0..<3 where b.frame.minY < 110 { app.collectionViews.firstMatch.swipeDown(velocity: .slow) }
            print("PROBE 行 \(row) label=\(b.label) frame=\(b.frame) hittable=\(b.isHittable) 同じ頭の数=\(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L(row))).count)")

            b.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()

            if !app.navigationBars.buttons["BackButton"].waitForExistence(timeout: 4), b.exists { b.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap() }
            _ = app.navigationBars.buttons["BackButton"].waitForExistence(timeout: 4)

            print("PROBE \(row) の上の帯のボタン=\(app.navigationBars.buttons.allElementsBoundByIndex.map { "\($0.identifier)|\($0.label)" })")
            let named = app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == '戻る' OR label == 'Back'")).firstMatch
            let back = named.exists ? named : app.navigationBars.buttons.element(boundBy: 0)
            XCTAssertTrue(back.exists, "\(row) から戻るボタンが無い")
            back.tap()
            if !app.navigationBars[L("Settings")].waitForExistence(timeout: 5) { printScreen("\(row) から戻れない"); XCTFail("\(row) から戻れない"); return }
        }
    }

    func testDimPastPersists() {
        launch()
        openSettings()

        func findRow() -> XCUIElement {
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Show Past Periods in Gray"))).firstMatch
            let list = app.collectionViews.firstMatch
            for _ in 0..<8 where !row.isHittable { list.swipeUp(velocity: .slow) }
            return row
        }
        let row = findRow()
        XCTAssertTrue(row.isHittable, "設定に過ぎた日を暗くするの行が無い")
        let before = row.label
        row.tap()
        XCTAssertTrue(app.navigationBars[L("Show Past Periods in Gray")].waitForExistence(timeout: 5), "過ぎた日を暗くするの画面が出ない")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "dim_past_page"; a.lifetime = .keepAlways; add(a)
        toggle("Show Past Periods in Gray")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        button("Done").tap()
        openSettings()
        let after = findRow()
        XCTAssertTrue(after.isHittable)
        XCTAssertNotEqual(after.label, before, "閉じて開き直すと戻っている")
    }

    func testYearGridToggle() {
        launch(extra: ["-SpiderPlus", "YES"])
        openSettings()
        app.swipeUp()
        XCTAssertTrue(tapIfExists(button("Show Year as Grid, Off")))
        toggle("Show Year as Grid")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(button("Show Year as Grid, On").waitForExistence(timeout: 3), "マス目がオンにならない")
    }

    func testWhatsNew() {
        launch()
        openSettings()
        XCTAssertTrue(tapIfExists(button("Show What’s New")))
        XCTAssertTrue(tapIfExists(button("OK"), timeout: 5), "お知らせが出ない")
    }
}

final class DisplayPaidTests: SpiderUITestCase {
    override func setUp() {
        super.setUp()
        Loc.lang = "en"
    }
    override func tearDown() {
        Loc.lang = "ja"
        super.tearDown()
    }

    let storedOn: [String: Any] = ["display.yearGrid": true, "display.dimPast": true, "display.handLabel": true, "display.hiddenScales": ["month"],
                                   "display.rollOn.year": true, "display.rollOn.month": true, "display.rollOn.day": true]
    let storedArgs: [String] = []

    func flip(_ sw: XCUIElement) {
        let knob = sw.switches.firstMatch.exists ? sw.switches.firstMatch : sw
        print("PROBE スイッチ \(sw.label) 値=\(sw.value as? String ?? "?") つまみ=\(knob.frame)")
        knob.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func display() -> [String: Any] { state()["display"] as? [String: Any] ?? [:] }
    func opens() -> Int { state()["paywallOpens"] as? Int ?? -1 }

    func openSettings() {
        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5), "設定が開かない")
    }

    func openRow(_ title: String) {
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        let list = app.collectionViews.firstMatch
        for _ in 0..<8 where !row.isHittable { list.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.isHittable, "\(title) の行が無い")
        print("PROBE 行 \(row.label)")
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "\(title) の画面が出ない")
    }

    func tapSwitchExpectPaywall(_ label: String) {
        let sw = app.switches[label].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 3), "\(label) のスイッチが無い")
        XCTAssertEqual(sw.value as? String, "0", "\(label) が使えないのにオンに見える")
        let before = opens()
        let bar = app.navigationBars["TimeSpinner Plus"]

        for n in 1...3 {
            flip(sw)
            if bar.waitForExistence(timeout: 3) { break }
            if !(sw.exists && (sw.value as? String) == "0") { break }
            print("PROBE \(label) を押し直す（\(n)回目が届かない）")
        }
        XCTAssertTrue(bar.waitForExistence(timeout: 6), "\(label) をオンにしても購入画面が開かない")
        XCTAssertEqual(opens(), before + 1, "\(label)：購入画面を開いた回数が1つ増えない")
        bar.buttons.firstMatch.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "購入画面が閉じない")
        XCTAssertEqual(sw.value as? String, "0", "\(label)：購入画面を閉じたらオンになっていた")
    }

    func testCountdownWithoutPlusOpensPaywall() {
        launch(extra: ["-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderDemoCountdown", "YES", "-SpiderPlus", "NO",
                       "-SpiderShotOpen", "edit", "-SpiderShotEditorCountdown", "YES"], defaults: ["scale": "month"])
        func shot(_ name: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a) }
        let sw = app.switches["EventCountdown"].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 10), "カウントダウンのスイッチが無い")
        sleep(1)
        shot("cd_1_on_without_plus")
        XCTAssertEqual(sw.value as? String, "1", "保存したオンが Plus なしで消えた")

        let before = opens()
        for _ in 1...3 where (sw.value as? String) == "1" { flip(sw); sleep(1) }
        XCTAssertEqual(sw.value as? String, "0", "Plus なしでオフにできない")
        XCTAssertEqual(opens(), before, "オフにしただけで購入画面が開いた")
        shot("cd_2_turned_off")

        let bar = app.navigationBars["TimeSpinner Plus"]
        for _ in 1...3 {
            flip(sw)
            if bar.waitForExistence(timeout: 3) { break }
            if !(sw.exists && (sw.value as? String) == "0") { break }
        }
        XCTAssertTrue(bar.waitForExistence(timeout: 6), "Plus なしでカウントダウンをオンにしても購入画面が開かない")
        XCTAssertEqual(opens(), before + 1, "購入画面を開いた回数が1つ増えない")
        let row = app.descendants(matching: .any)["paywall.feature.countdown"].firstMatch
        let list = app.scrollViews.firstMatch
        for _ in 0..<4 where !row.isHittable { list.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.exists, "購入画面の機能の並びにカウントダウンが無い")
        shot("cd_3_paywall")
        bar.buttons.firstMatch.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "購入画面が閉じない")
        sleep(1)
        XCTAssertEqual(sw.value as? String, "0", "購入画面を閉じたらカウントダウンがオンになっていた")
        shot("cd_4_closed_still_off")
    }

    func testNewUserFallsBackAndKeepsValues() {
        launch(extra: storedArgs + ["-SpiderDisplayLegacy", "NO", "-SpiderPlus", "NO", "-SpiderShotOpen", "settings"], defaults: storedOn)
        sleep(2)
        let d = display()
        print("PROBE 新しい人・Plus なし \(d)")
        XCTAssertEqual(d["free"] as? Bool, false)
        XCTAssertEqual(d["grid"] as? Bool, false, "マス目が戻っていない")
        XCTAssertEqual(d["dim"] as? Bool, false, "暗くするが戻っていない")
        XCTAssertEqual(d["hand"] as? Bool, false, "針の字が戻っていない")
        XCTAssertEqual(d["roll"] as? String, "year-1,month-1,day-1", "次の期間が戻っていない")
        XCTAssertEqual(d["visible"] as? [String], ["year", "month", "day"], "表示する期間が3つに戻っていない")
        XCTAssertEqual(d["entries"] as? [Bool], Array(repeating: false, count: 15), "ウィジェットの絵で使える扱いになっている")

        openRow("Show Past Periods in Gray")
        XCTAssertTrue(app.staticTexts["Shows past periods in gray on the yearly, monthly and daily wheels."].exists, "暗くするの説明が出ない")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "paid_dim_page"; a.lifetime = .keepAlways; add(a)
        tapSwitchExpectPaywall("Show Past Periods in Gray")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()

        openRow("Show Year as Grid")
        tapSwitchExpectPaywall("Show Year as Grid")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        openRow("Show Date and Time on the Hand")
        tapSwitchExpectPaywall("Show Date and Time on the Hand")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()

        openRow(L("Views to Show"))
        XCTAssertTrue(app.staticTexts["Views turned off don’t appear in the app or in the widget."].exists, "表示する期間の説明が出ない")
        let views = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); views.name = "paid_views_page"; views.lifetime = .keepAlways; add(views)
        let month = app.switches["Monthly"].firstMatch
        XCTAssertTrue(month.exists, "月間のスイッチが無い")
        XCTAssertEqual(month.value as? String, "1", "使えないのに月間が隠れて見える")
        let before = opens()
        let bar = app.navigationBars["TimeSpinner Plus"]
        for _ in 1...3 {
            flip(month)
            if bar.waitForExistence(timeout: 3) { break }
            if !(month.exists && (month.value as? String) == "1") { break }
        }
        XCTAssertTrue(bar.waitForExistence(timeout: 6), "月間を隠しても購入画面が開かない")
        XCTAssertEqual(opens(), before + 1)

        XCTAssertTrue(app.descendants(matching: .any)["paywall.feature.display"].firstMatch.exists, "購入画面に表示設定の札が無い")
        XCTAssertTrue(app.descendants(matching: .any)["paywall.preview.display"].firstMatch.exists, "購入画面に表示設定の見本が無い")
        let pw = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); pw.name = "paid_paywall"; pw.lifetime = .keepAlways; add(pw)
        bar.buttons.firstMatch.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
        XCTAssertEqual(month.value as? String, "1", "購入画面を閉じたら月間が隠れていた")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()

        openRow("Show Next in Passed Time")
        let rollBefore = opens()
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "Yearly", "Off")).firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 3), "年間の範囲の行が無い")
        print("PROBE 次の期間の年間の行 \(picker.label)")
        picker.tap()
        let until = app.buttons["Until Now"].firstMatch
        XCTAssertTrue(until.waitForExistence(timeout: 3), "範囲の選択肢が出ない")
        until.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 5), "次の期間を選んでも購入画面が開かない")
        XCTAssertEqual(opens(), rollBefore + 1)
        bar.buttons.firstMatch.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
        XCTAssertEqual(display()["roll"] as? String, "year-1,month-1,day-1", "購入画面を閉じたら次の期間がオンになっていた")

        app.terminate()
        launch(keep: true, extra: storedArgs + ["-SpiderDisplayLegacy", "NO", "-SpiderPlus", "YES"])
        sleep(2)
        let p = display()
        print("PROBE 新しい人・Plus あり \(p)")
        XCTAssertEqual(p["free"] as? Bool, true)
        XCTAssertEqual(p["grid"] as? Bool, true, "Plus でマス目が戻らない")
        XCTAssertEqual(p["dim"] as? Bool, true, "Plus で暗くするが戻らない")
        XCTAssertEqual(p["hand"] as? Bool, true, "Plus で針の字が戻らない（保存した値が消えた）")
        XCTAssertNotEqual(p["roll"] as? String, "year-1,month-1,day-1", "Plus で次の期間が戻らない")
        XCTAssertEqual(p["visible"] as? [String], ["year", "day"], "Plus で月間を隠したのが戻らない（保存した値が消えた）")
    }

    func testLegacyUserStaysFree() {
        launch(extra: storedArgs + ["-SpiderDisplayLegacy", "YES", "-SpiderPlus", "NO", "-SpiderShotOpen", "settings"], defaults: storedOn)
        sleep(2)
        let d = display()
        print("PROBE 前からの人・Plus なし \(d)")
        XCTAssertEqual(d["free"] as? Bool, true)
        XCTAssertEqual(d["grid"] as? Bool, true)
        XCTAssertEqual(d["dim"] as? Bool, true)
        XCTAssertEqual(d["hand"] as? Bool, true)
        XCTAssertEqual(d["visible"] as? [String], ["year", "day"])
        openRow("Show Year as Grid")
        let sw = app.switches["Show Year as Grid"].firstMatch
        let before = opens()
        for _ in 1...3 where (sw.value as? String) != "0" { flip(sw); usleep(1_500_000) }
        eventually("前からの人はマス目をオフにできる") { (sw.value as? String) == "0" }
        XCTAssertEqual(opens(), before, "前からの人に購入画面が開いた")
        app.navigationBars.buttons["BackButton"].firstMatch.tap()
        let entry = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch
        let list = app.collectionViews.firstMatch
        for _ in 0..<4 where !entry.isHittable { list.swipeDown(velocity: .slow) }
        XCTAssertTrue(tapIfExists(entry), "購入画面の入口が無い")
        XCTAssertTrue(app.navigationBars["TimeSpinner Plus"].waitForExistence(timeout: 5))
        sleep(1)
        XCTAssertFalse(app.descendants(matching: .any)["paywall.feature.display"].firstMatch.exists, "前からの人の購入画面に表示設定の札が出た")
        XCTAssertFalse(app.descendants(matching: .any)["paywall.preview.display"].firstMatch.exists, "前からの人の購入画面に表示設定の見本が出た")
        XCTAssertTrue(app.descendants(matching: .any)["paywall.cta"].firstMatch.exists || app.staticTexts["TimeSpinner Plus"].firstMatch.exists, "購入画面の中を読めていない")
        let pw = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); pw.name = "legacy_paywall"; pw.lifetime = .keepAlways; add(pw)
    }

    func testExpiryAcrossWidgetEntries() {
        let now = Date().timeIntervalSince1970
        let base: [String: Any] = storedOn.merging(["plus.everPurchased": true, "plus.lastTrial": true, "plus.lastEntitled": now - 60]) { a, _ in a }
        var soon = base; soon["plus.lastExpiry"] = now + 300
        launch(extra: storedArgs + ["-SpiderDisplayLegacy", "NO", "-SpiderNoProducts", "YES"], defaults: soon)
        eventually("期限の前は使えて、画面の値も保存した値になる", timeout: 20) { display()["free"] as? Bool == true && display()["grid"] as? Bool == true }
        let d = display()
        let entries = d["entries"] as? [Bool] ?? []
        print("PROBE 期限5分後 \(d)")
        XCTAssertEqual(d["free"] as? Bool, true, "期限の前なのに使えない")
        XCTAssertEqual(d["grid"] as? Bool, true)
        XCTAssertEqual(entries.count, 15)

        let on = entries.prefix { $0 }.count
        XCTAssertTrue((5...6).contains(on), "期限の前の絵の数が \(on)")
        XCTAssertFalse(entries.dropFirst(on).contains(true), "期限のあとの絵で使える扱いが残った \(entries)")

        let scales = d["entryScales"] as? [String] ?? []
        XCTAssertEqual(Array(scales.prefix(on)), Array(repeating: "day", count: on), "使える絵で月間を飛ばしていない \(scales)")
        XCTAssertEqual(Array(scales.dropFirst(on)), Array(repeating: "month", count: 15 - on), "期限のあとの絵で月間に戻らない \(scales)")
        app.terminate()

        var past = base; past["plus.lastExpiry"] = now - 86_400
        launch(extra: storedArgs + ["-SpiderDisplayLegacy", "NO", "-SpiderNoProducts", "YES"], defaults: past)
        sleep(4)
        let e = display()
        print("PROBE 期限は昨日 \(e)")
        XCTAssertEqual(e["free"] as? Bool, false, "期限が切れたのに使える")
        XCTAssertEqual(e["grid"] as? Bool, false, "期限が切れたのにマス目のまま")
        XCTAssertEqual(e["dim"] as? Bool, false)
        XCTAssertEqual(e["entries"] as? [Bool], Array(repeating: false, count: 15))
    }
}

final class JapaneseInputTests: SpiderUITestCase {

    func typeKana(_ keys: [String], into field: XCUIElement) {
        if app.keys["k"].firstMatch.waitForExistence(timeout: 2) {
            for k in keys { app.keys[k].firstMatch.tap() }
        } else {
            for k in keys { field.typeText(k) }
        }
    }

    func pressSpace(_ field: XCUIElement) {
        let space = app.keys.matching(NSPredicate(format: "label == '空白' OR label == 'space' OR label == '次候補'")).firstMatch
        if space.exists { space.tap() } else { field.typeText(" ") }
    }

    func convertAndCheck(_ field: XCUIElement, where name: String) {

        let kana = app.keys["た"].firstMatch.waitForExistence(timeout: 2)
        let head = kana ? "たか" : "かん"
        if kana { for k in ["た", "か"] { app.keys[k].firstMatch.tap() } } else { typeKana(["k", "a", "n", "j", "i"], into: field) }
        sleep(1)
        print("PROBE \(name) before=\((field.value as? String) ?? "")")
        if kana {

            let marked = (state()["marked"] as? String) ?? ""
            print("PROBE \(name) marked=\(marked)")
            XCTAssertEqual(marked, head, "\(name)：打った途中で確定している（変換中の文字：\(marked)）")
            return
        }
        pressSpace(field)
        sleep(1)
        let v = (field.value as? String) ?? ""
        print("PROBE \(name) after=\(v)")
        XCTAssertFalse(v.contains("kanji"), "\(name)：日本語入力を通っていない（\(v)）")
        XCTAssertFalse(v.contains(head), "\(name)：打った途中で確定している（\(v)）")
    }

    func testNewEventTitleFirstTyping() {
        launch()
        openNewEvent()
        let field = app.textFields["Title"].firstMatch
        field.tap()
        convertAndCheck(field, where: "新規予定の名前")
        button("Cancel").tap()
    }

    func testEditEventTitleFirstTyping() {
        launch()
        createEvent("A")
        openFromList("A")
        let field = app.textFields["Title"].firstMatch
        field.tap()
        convertAndCheck(field, where: "予定の編集の名前")
        button("Cancel").tap()
    }

    func testURLAndNotesFirstTyping() {
        launch()
        openNewEvent()
        app.swipeUp()
        let notes = app.textViews.firstMatch
        XCTAssertTrue(notes.waitForExistence(timeout: 3))
        notes.tap()
        convertAndCheck(notes, where: "メモ")
        button("Cancel").tap()
    }

    func testTagNameFirstTyping() {
        launch()
        button("Add Event").tap()
        XCTAssertTrue(openTagEditor(button("Trip")))
        let field = app.textFields["Name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()

        convertAndCheck(field, where: "タグの名前")
        button("Cancel").tap()
    }
}

final class DropTests: SpiderUITestCase {

    @discardableResult
    override func launch(keep: Bool = false, extra: [String] = [], seed: [[String: Any]]? = nil, defaults: [String: Any]? = nil, env: [String: String] = [:]) -> XCUIApplication {
        let a = super.launch(keep: keep, extra: extra, seed: seed, defaults: defaults, env: env)
        for attempt in 0..<10 {
            button("Daily").tap()
            if (0..<4).contains(where: { _ in usleep(250_000); return state()["scale"] as? String == "day" }) { print("PROBE 押す操作が届いた（\(attempt + 1)回目）"); break }
        }
        return a
    }

    let seed: [[String: Any]] = [["title": "かわ", "fromNow": 60, "length": 120, "monthYear": false],
                                 ["title": "はま", "fromNow": 180, "length": 60, "monthYear": false]]

    func dropFirstTagOnWork() -> String {
        button("Daily").tap()
        eventually("日間") { state()["scale"] as? String == "day" }
        openPanel()
        sleep(1)

        guard let work = wheel().first(where: { $0["title"] as? String == "かわ" }),
              let x = work["x"] as? Double, let y = work["y"] as? Double else { XCTFail("円に Work が無い"); return "" }
        let chip = app.buttons.matching(NSPredicate(format: "label != 'New Event' AND label != 'Close' AND NOT label MATCHES '^[0-9]+[dhm].*'")).allElementsBoundByIndex
            .first { $0.frame.minY > 500 && $0.isHittable }
        guard let chip else { XCTFail("タグが無い"); return "" }
        let name = chip.label
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let before = events().count
        for attempt in 0..<2 {
            chip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.8, thenDragTo: origin.withOffset(CGVector(dx: x, dy: y)), withVelocity: .slow, thenHoldForDuration: 0.5)

            if button("Add by Overwriting").waitForExistence(timeout: 3) || events().count > before { break }
            print("PROBE drop retry \(attempt)")
        }
        return name
    }

    func testDroppedTagNeverRepeats() {
        launch(extra: ["-SpiderRepeatTag", "YES"], seed: seed)
        let tags = state()["tags"] as? [[String: Any]] ?? []
        XCTAssertTrue(!tags.isEmpty && tags.allSatisfy { $0["repeat"] as? String == "weekly" }, "確かめの前提：タグに繰り返しが入っていない")
        let name = dropFirstTagOnWork()
        if button("Add Side by Side").waitForExistence(timeout: 3) { button("Add Side by Side").tap() }
        eventually("置いた予定ができる") { events().contains { $0["title"] as? String == name } }
        let new = events().first { $0["title"] as? String == name }
        print("PROBE 置いた予定 \(name) repeat=\(new?["repeat"] ?? "") repeatEnd=\(new?["repeatEnd"] ?? "")")
        XCTAssertEqual(new?["repeat"] as? String, "none", "タグの繰り返しが置いた予定に写った")
        XCTAssertTrue(new?["repeatEnd"] is NSNull, "繰り返しの終わりが写った")
    }

    func testCutIn() {
        launch(seed: seed)
        let before = events()
        let name = dropFirstTagOnWork()
        XCTAssertTrue(app.buttons[L("Add by Overwriting")].firstMatch.waitForExistence(timeout: 5), "重なったのに選ぶ画面が出ない")
        XCTAssertTrue(button("Add Side by Side").exists)
        button("Add by Overwriting").tap()
        sleep(1)
        assertOverwritten(before: before, after: events(), name: name)
    }

    func assertOverwritten(before: [[String: Any]], after ev: [[String: Any]], name: String) {
        print("PROBE cutIn \(ev.map { "\($0["title"] ?? "") \($0["start"] ?? "")〜\($0["end"] ?? "")" })")
        guard let new = ev.first(where: { $0["title"] as? String == name }),
              let ns = new["start"] as? String, let ne = new["end"] as? String else { return XCTFail("置いた予定が無い") }
        for old in before {
            guard let title = old["title"] as? String, let os = old["start"] as? String, let oe = old["end"] as? String, os < ne && oe > ns else { continue }
            let now = ev.filter { $0["title"] as? String == title }.compactMap { e -> (String, String)? in
                guard let s = e["start"] as? String, let en = e["end"] as? String else { return nil }; return (s, en)
            }.sorted { $0.0 < $1.0 }
            var want: [(String, String)] = []
            if os < ns { want.append((os, ns)) }
            if oe > ne { want.append((ne, oe)) }
            XCTAssertEqual(now.map { "\($0.0)〜\($0.1)" }, want.map { "\($0.0)〜\($0.1)" }, "\(title) の重なった部分だけが上書きされていない")
        }
        for old in before {
            guard let os = old["start"] as? String, let oe = old["end"] as? String, !(os < ne && oe > ns) else { continue }
            XCTAssertTrue(ev.contains { $0["title"] as? String == old["title"] as? String && $0["start"] as? String == os && $0["end"] as? String == oe }, "重ならない予定が動いた：\(old["title"] ?? "")")
        }
        let timed = ev.compactMap { e -> (String, String)? in
            guard let s = e["start"] as? String, let en = e["end"] as? String else { return nil }; return (s, en)
        }.sorted { $0.0 < $1.0 }
        for (a, b) in zip(timed, timed.dropFirst()) { XCTAssertLessThanOrEqual(a.1, b.0, "割り込んだ後も重なっている：\(a) と \(b)") }
    }

    func testSideBySide() {
        launch(seed: seed)
        let name = dropFirstTagOnWork()
        XCTAssertTrue(tapIfExists(button("Add Side by Side")), "重なったのに選ぶ画面が出ない")
        sleep(1)
        let ev = events()
        XCTAssertEqual(ev.filter { $0["title"] as? String == "かわ" }.count, 1, "並列なのに Work が動いた")
        XCTAssertNotNil(ev.first { $0["title"] as? String == name })
    }

    func testCancelAddsNothing() {
        launch(seed: seed)
        _ = dropFirstTagOnWork()
        if !button("Add by Overwriting").waitForExistence(timeout: 5) {
            printScreen("選ぶ画面が出ない")
            print("PROBE cancel events=\(events().map { "\($0["title"] ?? "") \($0["start"] ?? "")" }) wheel=\(wheel().map { "\($0["title"] ?? "") \($0["x"] ?? "") \($0["y"] ?? "")" })")
            XCTFail("選ぶ画面が出ない"); return
        }

        if button("Cancel").exists { button("Cancel").tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        XCTAssertTrue(button("Add by Overwriting").waitForNonExistence(timeout: 3), "選ぶ画面が閉じない")
        sleep(1)
        XCTAssertEqual(events().count, 2, "やめたのに予定が増えた")
    }

    private func chooseOverlapMode(_ key: String) {
        button("Settings").tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Event Overlap"))).firstMatch
        for _ in 0..<4 where !row.isHittable { app.swipeUp() }

        XCTAssertTrue(row.label.hasSuffix(L("Show Choices")), "初めの値が選択肢を出すでない：\(row.label)")
        row.tap()
        let choice = app.buttons[L(key)].firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 5), "中に \(key) の行が無い")
        choice.tap()
        eventually("\(key) が選ばれる") { choice.isSelected }
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "ov_settings_\(key)"; a.lifetime = .keepAlways; add(a)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.hasSuffix(L(key)), "一覧の行の値が変わらない：\(row.label)")
        button("Done").tap()
    }

    func testSettingSideBySideAddsSideBySide() {
        launch(seed: seed)
        chooseOverlapMode("Add Side by Side")
        let name = dropFirstTagOnWork()
        sleep(2)
        XCTAssertFalse(app.buttons[L("Add by Overwriting")].exists, "並列に追加なのに選ぶ画面が出た")
        XCTAssertNotNil(events().first { $0["title"] as? String == name }, "追加されない")
        XCTAssertEqual(events().filter { $0["title"] as? String == "かわ" }.count, 1, "並列に追加なのに重なった予定が分かれた")
    }

    func testSettingCutInAddsCutIn() {
        launch(seed: seed)
        chooseOverlapMode("Add by Overwriting")
        let before = events()
        let name = dropFirstTagOnWork()
        sleep(2)
        XCTAssertFalse(app.buttons[L("Add Side by Side")].exists, "割り込みで追加なのに選ぶ画面が出た")
        assertOverwritten(before: before, after: events(), name: name)
    }

    func moveHamaOntoKawa() {
        button("Daily").tap()
        eventually("日間") { state()["scale"] as? String == "day" }
        sleep(1)
        guard let kawa = wheel().first(where: { $0["title"] as? String == "かわ" }), let kx = kawa["x"] as? Double, let ky = kawa["y"] as? Double,
              let hama = wheel().first(where: { $0["title"] as? String == "はま" }), let hx = hama["x"] as? Double, let hy = hama["y"] as? Double
        else { XCTFail("円に かわ・はま が無い"); return }
        let origin = app.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: hx, dy: hy))
            .press(forDuration: 0.8, thenDragTo: origin.withOffset(CGVector(dx: kx, dy: ky)), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    func span(_ title: String, _ ev: [[String: Any]]) -> [String] {
        ev.filter { $0["title"] as? String == title }.compactMap { e in
            guard let s = e["start"] as? String, let en = e["end"] as? String else { return nil }; return "\(s)〜\(en)"
        }.sorted()
    }

    func testMoveOverlapOverwrite() {
        launch(seed: seed)
        let before = events()
        moveHamaOntoKawa()
        XCTAssertTrue(button("Add by Overwriting").waitForExistence(timeout: 5), "動かした先が重なったのに選ぶ画面が出ない")
        XCTAssertTrue(button("Add Side by Side").exists)
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "ov_move_dialog"; a.lifetime = .keepAlways; add(a)
        button("Add by Overwriting").tap()
        sleep(1)
        let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); b.name = "ov_move_after"; b.lifetime = .keepAlways; add(b)
        let after = events()
        XCTAssertNotEqual(span("はま", after), span("はま", before), "はまが動いていない")
        assertOverwritten(before: before.filter { $0["title"] as? String != "はま" }, after: after, name: "はま")
    }

    func testMoveOverlapSideBySide() {
        launch(seed: seed)
        let before = events()
        moveHamaOntoKawa()
        XCTAssertTrue(tapIfExists(button("Add Side by Side"), timeout: 5), "動かした先が重なったのに選ぶ画面が出ない")
        sleep(1)
        let after = events()
        XCTAssertEqual(span("かわ", after), span("かわ", before), "並列なのに かわ が変わった")
        XCTAssertNotEqual(span("はま", after), span("はま", before), "はまが動いていない")
    }

    func testMoveOverlapCancel() {
        launch(seed: seed)
        let before = events()
        moveHamaOntoKawa()
        XCTAssertTrue(button("Add by Overwriting").waitForExistence(timeout: 5), "動かした先が重なったのに選ぶ画面が出ない")
        if button("Cancel").exists { button("Cancel").tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        XCTAssertTrue(button("Add by Overwriting").waitForNonExistence(timeout: 3), "選ぶ画面が閉じない")
        sleep(1)
        XCTAssertEqual(span("はま", events()), span("はま", before), "やめたのに はま が動いた")
        XCTAssertEqual(span("かわ", events()), span("かわ", before), "やめたのに かわ が変わった")
    }

    func testSettingOverwriteMoves() {
        launch(seed: seed)
        chooseOverlapMode("Add by Overwriting")
        let before = events()
        moveHamaOntoKawa()
        sleep(2)
        XCTAssertFalse(app.buttons[L("Add Side by Side")].exists, "上書きなのに選ぶ画面が出た")
        assertOverwritten(before: before.filter { $0["title"] as? String != "はま" }, after: events(), name: "はま")
    }

    let editorSeed: [[String: Any]] = [["title": "かわ", "fromNow": 0, "length": 240, "monthYear": false]]

    func openEditorFromFirstTag() -> String {
        button("Daily").tap()
        eventually("日間") { state()["scale"] as? String == "day" }
        openPanel()
        sleep(1)
        let chip = app.buttons.matching(NSPredicate(format: "label != 'New Event' AND label != 'Close' AND NOT label MATCHES '^[0-9]+[dhm].*'")).allElementsBoundByIndex
            .first { $0.frame.minY > 500 && $0.isHittable }
        guard let chip else { XCTFail("タグが無い"); return "" }
        let name = chip.label
        chip.tap()
        XCTAssertTrue(tapIfExists(app.buttons["TagChoice.add"].firstMatch, timeout: 5), "タグの2択が出ない")
        XCTAssertTrue(button("Save").waitForExistence(timeout: 5), "予定を追加の画面が開かない")
        return name
    }

    func saveExpectingChoice() -> Bool {
        for _ in 0..<3 {
            button("Save").tap()
            if button("Add by Overwriting").waitForExistence(timeout: 3) { return true }
            if !button("Save").exists { return false }
        }
        return false
    }

    func testEditorNewOverlapOverwrite() {
        launch(seed: editorSeed)
        let before = events()
        let name = openEditorFromFirstTag()
        XCTAssertTrue(saveExpectingChoice(), "保存すると重なるのに選ぶ画面が出ない")
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "ov_editor_dialog"; a.lifetime = .keepAlways; add(a)
        button("Add by Overwriting").tap()
        XCTAssertTrue(button("Save").waitForNonExistence(timeout: 5), "保存しても編集画面が閉じない")
        sleep(1)
        assertOverwritten(before: before, after: events(), name: name)
    }

    func testEditorOverlapCancelKeepsEditor() {
        launch(seed: editorSeed)
        _ = openEditorFromFirstTag()
        XCTAssertTrue(saveExpectingChoice(), "保存すると重なるのに選ぶ画面が出ない")

        for _ in 0..<3 where button("Add by Overwriting").exists {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
            _ = button("Add by Overwriting").waitForNonExistence(timeout: 3)
        }
        XCTAssertFalse(button("Add by Overwriting").exists, "選ぶ画面が閉じない")
        XCTAssertTrue(button("Save").exists, "やめたのに編集画面が閉じた")
        XCTAssertEqual(events().count, 1, "やめたのに予定が増えた")
    }

    func testOldSwitchOffCarriesOver() {
        launch(seed: seed, defaults: ["add.askOverlap": false])
        let name = dropFirstTagOnWork()
        sleep(2)
        XCTAssertFalse(app.buttons[L("Add by Overwriting")].exists, "前のスイッチがオフなのに選ぶ画面が出た")
        XCTAssertNotNil(events().first { $0["title"] as? String == name })
    }
}

final class PaywallTests: SpiderUITestCase {
    override func setUp() {
        super.setUp()

        let left = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if left.waitForExistence(timeout: 1) {
            print("PROBE 前のテストの窓が残っていた=\(left.label)")
            left.buttons.element(boundBy: 0).tap()
            sleep(5)
        }
        _ = try? localStoreKit()
    }

    func testOfflineGraceRules() {
        let now = Date().timeIntervalSince1970, day = 86_400.0
        let cases: [(String, [String: Any], Bool)] = [
            ("トライアル・期限は昨日・最後に確かめたのは2日前", ["plus.lastExpiry": now - day, "plus.lastTrial": true, "plus.lastEntitled": now - 2 * day], false),
            ("トライアル・期限は明日・最後に確かめたのは1時間前", ["plus.lastExpiry": now + day, "plus.lastTrial": true, "plus.lastEntitled": now - 3600], true),
            ("払っている月額・期限は昨日・最後に確かめたのは2日前", ["plus.lastExpiry": now - day, "plus.lastTrial": false, "plus.lastEntitled": now - 2 * day], true),
            ("払っている月額・期限は4日前・最後に確かめたのは5日前", ["plus.lastExpiry": now - 4 * day, "plus.lastTrial": false, "plus.lastEntitled": now - 5 * day], false),
            ("買い切り・最後に確かめたのは10日前", ["plus.lastLifetime": true, "plus.lastEntitled": now - 10 * day], true),
            ("買い切り・最後に確かめたのは31日前", ["plus.lastLifetime": true, "plus.lastEntitled": now - 31 * day], true),
            ("買い切り・最後に確かめたのは1年前", ["plus.lastLifetime": true, "plus.lastEntitled": now - 365 * day], true),
        ]
        for (label, values, expected) in cases {
            var defaults = values
            defaults["plus.everPurchased"] = true
            launch(extra: ["-SpiderNoProducts", "YES"], defaults: defaults)
            sleep(4)
            let plus = state()["plus"] as? Bool
            print("PROBE \(label) plus=\(String(describing: plus)) 期待=\(expected)")
            XCTAssertEqual(plus, expected, label)
            app.terminate()
        }
    }

    func testShootPaywallTop() {
        defer { Loc.lang = "ja" }

        let env = ProcessInfo.processInfo.environment
        let langs = env["SPIDER_UITEST_LANGS"]?.components(separatedBy: ",") ?? ["en", "ko", "zh-Hans", "zh-Hant", "ja"]
        let size = env["SPIDER_UITEST_TEXTSIZE"].map { ["-UIPreferredContentSizeCategoryName", $0] } ?? []
        for lang in langs {
            Loc.lang = lang
            launch(extra: ["-SpiderStorefront", "JPN", "-SpiderShotOpen", "settings"] + size)
            sleep(3)
            XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch), "\(lang)：購入画面の入口が無い")
            sleep(3)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "paywall_top_\(lang)"; a.lifetime = .keepAlways; add(a)
            app.terminate()
        }
    }

    func testStoredPlusDropsWithoutEntitlement() {
        let now = Date().timeIntervalSince1970, day = 86_400.0
        let stored: [String: Any] = ["plus.fullEff": true, "plus.everPurchased": true, "plus.lastEntitled": now]
        let cases: [(String, [String: Any])] = [
            ("買い切り", ["plus.lastLifetime": true]),
            ("月額", ["plus.lastExpiry": now + day, "plus.lastTrial": false]),
            ("トライアル", ["plus.lastExpiry": now + day, "plus.lastTrial": true]),
        ]
        for (label, values) in cases {
            launch(extra: ["-SpiderNoProducts", "YES"], defaults: stored.merging(values) { a, _ in a })
            sleep(5)
            let offline = state()["plus"] as? Bool
            print("PROBE \(label) ストアを読めない plus=\(String(describing: offline))")
            XCTAssertEqual(offline, true, "\(label)：入れた値が届いていない")
            app.terminate()

            launch(defaults: stored.merging(values) { a, _ in a })
            eventually("\(label)：無料に戻らない", timeout: 20) { state()["plus"] as? Bool == false }
            print("PROBE \(label) ストアを読める plus=\(String(describing: state()["plus"]))")
            app.terminate()
        }
    }

    private static let paywallOperations = ["閉じる", "下へ払う", "プラン", "購入", "復元", "規約"]
    private static let seFrame = ["-SpiderFrameW", "375", "-SpiderFrameH", "647"]
    private var paywallBar: XCUIElement { app.navigationBars["TimeSpinner Plus"] }

    private func openPaywall(busy: String?, frame: [String], lockLimit: Int = 3600) {
        launch(extra: ["-SpiderStorefront", "JPN", "-SpiderShotOpen", "paywall", "-SpiderTestLockLimit", String(lockLimit)]
               + (busy.map { ["-SpiderTestBusy", $0] } ?? []) + frame)
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 10), "購入画面が開かない")
        sleep(1)
    }

    private func pressEffect(_ operation: String) -> Bool {
        let center = CGVector(dx: 0.5, dy: 0.5)
        func scrolled(_ id: String) -> XCUIElement {
            let e = app.descendants(matching: .any)[id].firstMatch
            var n = 0
            while !e.isHittable, n < 8 { app.swipeUp(velocity: .slow); n += 1 }
            XCTAssertTrue(e.isHittable, "\(id) までスクロールできない")
            return e
        }
        switch operation {
        case "閉じる":
            paywallBar.buttons.firstMatch.coordinate(withNormalizedOffset: center).tap()
            sleep(2)
            return !paywallBar.exists
        case "下へ払う":
            paywallBar.coordinate(withNormalizedOffset: center)
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
            sleep(2)
            return !paywallBar.exists
        case "プラン":

            func notes() -> [String] {
                app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '・' OR label BEGINSWITH '•'")).allElementsBoundByIndex.map(\.label)
            }
            let card = scrolled("paywall.plan.com.artemis.spider.plus.monthly")
            let before = notes()
            XCTAssertFalse(before.isEmpty, "金額の行が見つからない")
            card.coordinate(withNormalizedOffset: center).tap()
            sleep(1)
            return notes() != before
        case "購入":

            let cta = scrolled("paywall.cta")
            let before = cta.label
            cta.coordinate(withNormalizedOffset: center).tap()
            var effect = false
            for _ in 0..<5 where !effect {
                effect = cta.label != before
                usleep(300_000)
            }

            let signIn = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
            if effect, signIn.waitForExistence(timeout: 10) { signIn.buttons.element(boundBy: 0).tap() }
            return effect
        case "復元":
            let row = scrolled("paywall.restore")
            let before = row.label
            row.coordinate(withNormalizedOffset: center).tap()
            for _ in 0..<10 {
                if row.label != before || app.alerts.count > 0 { return true }
                usleep(300_000)
            }
            return false
        case "規約":

            scrolled("paywall.terms").coordinate(withNormalizedOffset: center).tap()
            return XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").wait(for: .runningForeground, timeout: 6)
        default:
            XCTFail(operation)
            return false
        }
    }

    func testPaywallBusyBlocksOperations() {
        defer { Loc.lang = "ja" }
        let env = ProcessInfo.processInfo.environment
        let langs = env["SPIDER_UITEST_LANGS"]?.components(separatedBy: ",") ?? ["en", "ja", "ko", "zh-Hans", "zh-Hant"]
        let operations = env["SPIDER_UITEST_OPS"]?.components(separatedBy: ",") ?? Self.paywallOperations
        var worked: [String] = []
        for kind in ["purchasing", "restoring"] {
            for lang in langs {
                for frame in lang == "en" ? [[], Self.seFrame] : [Self.seFrame] {
                    let name = "\(kind)_\(lang)_\(frame.isEmpty ? "full" : "se")"
                    Loc.lang = lang
                    openPaywall(busy: kind, frame: frame)
                    let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                    a.name = "busy_\(name)"; a.lifetime = .keepAlways; add(a)
                    for operation in operations {
                        let effect = pressEffect(operation)
                        print("PROBE \(name) \(operation) 効いた=\(effect)")
                        guard effect else { continue }
                        worked.append("\(name) \(operation)")
                        app.terminate()
                        openPaywall(busy: kind, frame: frame)
                    }
                    let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                    b.name = "busy_\(name)_bottom"; b.lifetime = .keepAlways; add(b)
                    app.terminate()
                }
            }
        }
        XCTAssertEqual(worked, [], "購入中・復元中に効いた操作がある")
    }

    func testPaywallLockExpires() {
        defer { Loc.lang = "ja" }
        let langs = ProcessInfo.processInfo.environment["SPIDER_UITEST_LANGS"]?.components(separatedBy: ",") ?? ["en", "ja", "ko", "zh-Hans", "zh-Hant"]
        var runs: [(String, String, [String])] = []
        for lang in langs { runs.append(("purchasing", lang, Self.seFrame)) }
        runs.append(("purchasing", "en", []))
        runs.append(("restoring", "en", Self.seFrame))
        for (kind, lang, frame) in runs {
            let name = "\(kind)_\(lang)_\(frame.isEmpty ? "full" : "se")"
            Loc.lang = lang
            openPaywall(busy: kind, frame: frame, lockLimit: 25)
            XCTAssertFalse(pressEffect("閉じる"), "\(name)：上限の前に閉じた")
            sleep(25)
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "expired_\(name)"; shot.lifetime = .keepAlways; add(shot)
            XCTAssertFalse(pressEffect("購入"), "\(name)：上限のあとに購入ボタンが効いた")
            XCTAssertFalse(pressEffect("復元"), "\(name)：上限のあとに復元が効いた")
            print("PROBE \(name) 上限のあと 閉じる")
            XCTAssertTrue(pressEffect("閉じる"), "\(name)：上限のあとも閉じられない")
            app.terminate()
        }
    }

    func testPaywallLockExpiredAfterReopen() {
        defer { Loc.lang = "ja" }
        Loc.lang = "en"
        openPaywall(busy: "purchasing", frame: [], lockLimit: 12)
        sleep(14)
        XCTAssertTrue(pressEffect("下へ払う"), "上限のあとも下へ払って閉じられない")
        let gear = app.buttons["gearshape"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 5), "設定の入口が無い")
        gear.tap()
        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch), "購入画面の入口が無い")
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 5), "開き直せない")
        sleep(1)
        XCTAssertTrue(pressEffect("閉じる"), "開き直すとまた閉じられない")
    }

    func testPaywallLockIgnoresAppleDialog() throws {
        let session = try localStoreKit()
        defer {
            session.clearTransactions()
            Loc.lang = "ja"
        }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 20)
        let cta = app.descendants(matching: .any)["paywall.cta"].firstMatch
        var n = 0
        while !cta.isHittable, n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        cta.tap()
        let dismissSheet = XCUIApplication(bundleIdentifier: "com.apple.ServicesPaymentAngel").buttons["dismiss"]
        let signIn = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        eventually("Apple の窓が出る", timeout: 30) { dismissSheet.exists || signIn.exists }
        sleep(26)
        let during = paywallBar.buttons.firstMatch.isEnabled
        print("PROBE Apple の窓が26秒 Close有効=\(during)")
        XCTAssertFalse(during, "Apple の窓の時間を上限に数えた")
        if dismissSheet.exists { dismissSheet.tap() } else { signIn.buttons.element(boundBy: 0).tap() }

        var waited = 0
        while waited < 130, !paywallBar.buttons.firstMatch.isEnabled { sleep(2); waited += 2 }
        print("PROBE 窓を閉じて\(waited)秒 Close有効=\(paywallBar.buttons.firstMatch.isEnabled) 購入有効=\(cta.isEnabled)")
        XCTAssertTrue(paywallBar.buttons.firstMatch.isEnabled, "キャンセルのあと上限を超えても閉じられない")
        XCTAssertTrue(pressEffect("閉じる"), "キャンセルのあと閉じられない")
    }

    private func localStoreKit() throws -> SKTestSession {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let session = try SKTestSession(contentsOf: root.appendingPathComponent("Spider.storekit"))
        session.clearTransactions()
        session.disableDialogs = false
        return session
    }

    private func tapBuyAndWaitForSheet() -> XCUIElement {
        let cta = app.descendants(matching: .any)["paywall.cta"].firstMatch
        var n = 0
        while !cta.isHittable, n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        cta.tap()
        let pay = XCUIApplication(bundleIdentifier: "com.apple.ServicesPaymentAngel").buttons["pay-now"]

        let signIn = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        eventually("購入の窓が出る", timeout: 240) {
            if signIn.exists, signIn.buttons["OK"].exists { signIn.buttons["OK"].tap() }
            return pay.exists
        }
        return pay
    }

    private func waitCloseAfterStall(_ label: String, within: Int) {
        let close = paywallBar.buttons.firstMatch
        var seconds = 0
        while seconds < within, !close.isEnabled {
            if app.alerts.firstMatch.exists {
                print("PROBE \(label) 窓=\(app.alerts.firstMatch.label)")
                app.alerts.firstMatch.buttons.element(boundBy: 0).tap()
            }
            if seconds % 10 == 0 { print("PROBE \(label) \(seconds)秒 Close有効=\(close.isEnabled) 状態=\(app.state.rawValue)") }
            sleep(2)
            seconds += 2
        }
        print("PROBE \(label) \(seconds)秒で Close有効=\(close.isEnabled)")
        XCTAssertTrue(close.isEnabled, "\(label)：\(within)秒待っても閉じられない")
        XCTAssertTrue(pressEffect("閉じる"), "\(label)：閉じられない")
    }

    func testPurchaseSheetDies() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 15)
        _ = tapBuyAndWaitForSheet()
        print("PROBE ANGEL_KILL")
        sleep(3)
        waitCloseAfterStall("窓が落ちた", within: 100)
    }

    func testPurchaseSheetNeverShows() throws {
        let session = try localStoreKit()
        defer {
            print("PROBE ANGEL_LOOP_END")
            session.clearTransactions()
        }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 15)
        let cta = app.descendants(matching: .any)["paywall.cta"].firstMatch
        var n = 0
        while !cta.isHittable, n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        print("PROBE ANGEL_LOOP")
        sleep(3)
        cta.tap()
        waitCloseAfterStall("窓が出ない", within: 150)
    }

    func testPurchaseSheetStaysUntilCap() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        launch(extra: ["-SpiderStorefront", "JPN", "-SpiderShotOpen", "paywall", "-SpiderTestLockLimit", "3600", "-SpiderTestLockCap", "20"])
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 10), "購入画面が開かない")
        sleep(1)
        _ = tapBuyAndWaitForSheet()
        let close = paywallBar.buttons.firstMatch
        eventually("窓が出たままでも上限で閉じられるようになる", timeout: 40) { close.isEnabled }
        print("PROBE 窓が出たまま Close有効=\(close.isEnabled)")
        XCUIApplication(bundleIdentifier: "com.apple.ServicesPaymentAngel").buttons["dismiss"].tap()
        sleep(4)
        let cta = app.descendants(matching: .any)["paywall.cta"].firstMatch
        print("PROBE 窓を閉じたあと Close有効=\(close.isEnabled) 購入有効=\(cta.isEnabled)")
        XCTAssertTrue(cta.isEnabled, "窓を閉じたあと購入ボタンが戻らない")
        XCTAssertTrue(pressEffect("閉じる"), "窓を閉じたあと閉じられない")
    }

    func testPurchaseSuccessKeepsLockUntilDialogOK() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [])
        XCTAssertEqual(state()["plus"] as? Bool, false, "最初から Plus になっている")
        tapBuyAndWaitForSheet().tap()
        let done = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 60), "完了の窓が出ない")
        print("PROBE 完了の窓=\(done.label)")
        sleep(5)
        XCTAssertTrue(paywallBar.exists, "完了の窓の間に購入画面が閉じた")
        let during = paywallBar.buttons.firstMatch.isEnabled
        print("PROBE 完了の窓が5秒 購入画面=\(paywallBar.exists) Close有効=\(during)")
        XCTAssertFalse(during, "完了の窓の間に閉じられる")
        done.buttons.element(boundBy: 0).tap()
        eventually("OK のあと購入画面が閉じる", timeout: 20) { !paywallBar.exists }
        XCTAssertEqual(state()["plus"] as? Bool, true, "購入のあと Plus にならない")
        print("PROBE OK のあと 購入画面=\(paywallBar.exists) plus=\(String(describing: state()["plus"]))")
        app.terminate()
    }

    func testPurchaseFailureUnlocks() throws {
        let session = try localStoreKit()
        func wait(_ work: @escaping @Sendable () async -> Void) {
            let done = DispatchSemaphore(value: 0)
            Task {
                await work()
                done.signal()
            }
            _ = done.wait(timeout: .now() + 10)
        }
        defer {
            wait { try? await session.setSimulatedError(nil, forAPI: .purchase) }
            session.clearTransactions()
        }
        wait { try? await session.setSimulatedError(.generic(.unknown), forAPI: .purchase) }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 3600)
        let cta = app.descendants(matching: .any)["paywall.cta"].firstMatch
        var n = 0
        while !cta.isHittable, n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        cta.tap()
        let pay = XCUIApplication(bundleIdentifier: "com.apple.ServicesPaymentAngel").buttons["pay-now"]
        let alert = app.alerts.firstMatch
        eventually("購入の窓かエラーの窓が出る", timeout: 40) { pay.exists || alert.exists }
        if pay.exists { pay.tap() }
        XCTAssertTrue(alert.waitForExistence(timeout: 40), "失敗の窓が出ない")
        print("PROBE 失敗の窓=\(alert.label)")
        alert.buttons.element(boundBy: 0).tap()
        eventually("失敗のあと Close が戻る", timeout: 10) { paywallBar.buttons.firstMatch.isEnabled }
        eventually("失敗のあと購入ボタンが戻る", timeout: 10) { cta.isEnabled }
        print("PROBE 失敗のあと Close有効=\(paywallBar.buttons.firstMatch.isEnabled) 購入有効=\(cta.isEnabled)")
        XCTAssertTrue(pressEffect("閉じる"), "失敗のあと閉じられない")
    }

    private func tapRestoreAndWaitForSignIn() -> XCUIElement {
        let row = app.descendants(matching: .any)["paywall.restore"].firstMatch
        var n = 0
        while !row.isHittable, n < 8 { app.swipeUp(velocity: .slow); n += 1 }
        row.tap()

        let signIn = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        XCTAssertTrue(signIn.waitForExistence(timeout: 40), "サインインの窓が出ない")
        print("PROBE サインインの窓=\(signIn.label)")
        return signIn
    }

    func testRestoreNotFoundUnlocks() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 3600)
        let signIn = tapRestoreAndWaitForSignIn()
        sleep(3)
        XCTAssertFalse(paywallBar.buttons.firstMatch.isEnabled, "サインインの窓の間に閉じられる")
        signIn.buttons["OK"].tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 40), "復元の結果の窓が出ない")
        print("PROBE 復元の窓=\(alert.label)")
        alert.buttons.element(boundBy: 0).tap()
        eventually("復元のあと Close が戻る", timeout: 10) { paywallBar.buttons.firstMatch.isEnabled }
        XCTAssertTrue(pressEffect("閉じる"), "復元のあと閉じられない")
    }

    func testRestoreFoundUnlocks() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 3600)
        let signIn = tapRestoreAndWaitForSignIn()
        let bought = DispatchSemaphore(value: 0)
        Task {
            _ = try? await session.buyProduct(identifier: "com.artemis.spider.plus.lifetime")
            bought.signal()
        }
        _ = bought.wait(timeout: .now() + 20)
        signIn.buttons["OK"].tap()
        eventually("復元のあと Close が戻る", timeout: 40) { paywallBar.buttons.firstMatch.isEnabled }
        let active = app.staticTexts["TimeSpinner Plus is active."]
        XCTAssertTrue(active.waitForExistence(timeout: 10), "復元のあと Plus の札が出ない")
        print("PROBE 復元で見つかった Close有効=\(paywallBar.buttons.firstMatch.isEnabled) 札=\(active.exists)")
        XCTAssertTrue(pressEffect("閉じる"), "復元のあと閉じられない")
    }

    func testRestoreCancelUnlocks() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 3600)
        let signIn = tapRestoreAndWaitForSignIn()
        sleep(3)
        let close = paywallBar.buttons.firstMatch
        XCTAssertFalse(close.isEnabled, "窓の間に閉じられる")
        signIn.buttons["Cancel"].tap()
        eventually("キャンセルのあと Close が戻る", timeout: 30) { close.isEnabled }
        print("PROBE 復元をキャンセル Close有効=\(close.isEnabled)")
        XCTAssertTrue(pressEffect("閉じる"), "キャンセルのあと閉じられない")
    }

    func testRestoreWindowExpiredDoesNotStick() throws {
        let session = try localStoreKit()
        defer { session.clearTransactions() }
        Loc.lang = "en"
        launch(extra: ["-SpiderStorefront", "JPN", "-SpiderTestLockLimit", "5"])
        openPaywallFromSettings()
        let signIn = tapRestoreAndWaitForSignIn()
        sleep(8)
        let close = paywallBar.buttons.firstMatch
        print("PROBE 復元の窓が8秒 Close有効=\(close.isEnabled)")
        close.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(4)
        print("PROBE Close の位置を押した 購入画面=\(paywallBar.exists) 窓=\(signIn.exists)")
        add(XCTAttachment(screenshot: XCUIScreen.main.screenshot()))
        if signIn.exists { signIn.buttons["Cancel"].tap() }
        eventually("購入画面を閉じられる", timeout: 30) {
            if !paywallBar.exists { return true }
            if close.isEnabled { close.tap() }
            return !paywallBar.exists
        }

        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch), "購入画面の入口が無い")
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 10), "開き直せない")
        let row = app.descendants(matching: .any)["paywall.restore"].firstMatch
        var n = 0
        while !row.isHittable, n < 8 { app.swipeUp(velocity: .slow); n += 1 }
        eventually("開き直すと復元が押せる", timeout: 30) { row.isEnabled }
        print("PROBE 開き直した 復元有効=\(row.isEnabled)")
    }

    func testRestoreFailureUnlocks() throws {
        let session = try localStoreKit()
        func wait(_ work: @escaping @Sendable () async -> Void) {
            let done = DispatchSemaphore(value: 0)
            Task {
                await work()
                done.signal()
            }
            _ = done.wait(timeout: .now() + 10)
        }
        defer {
            wait { try? await session.setSimulatedError(nil, forAPI: .appStoreSync) }
            session.clearTransactions()
        }
        wait { try? await session.setSimulatedError(.generic(.unknown), forAPI: .appStoreSync) }
        Loc.lang = "en"
        openPaywall(busy: nil, frame: [], lockLimit: 3600)
        let row = app.descendants(matching: .any)["paywall.restore"].firstMatch
        var n = 0
        while !row.isHittable, n < 8 { app.swipeUp(velocity: .slow); n += 1 }
        row.tap()
        let signIn = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        let alert = app.alerts.firstMatch
        eventually("サインインの窓か結果の窓が出る", timeout: 40) { signIn.exists || alert.exists }
        if signIn.exists { signIn.buttons["OK"].tap() }
        XCTAssertTrue(alert.waitForExistence(timeout: 40), "失敗の窓が出ない")
        print("PROBE 復元の失敗の窓=\(alert.label)")
        alert.buttons.element(boundBy: 0).tap()
        eventually("失敗のあと Close が戻る", timeout: 10) { paywallBar.buttons.firstMatch.isEnabled }
        XCTAssertTrue(pressEffect("閉じる"), "失敗のあと閉じられない")
    }

    private func openPaywallFromSettings() {
        let gear = app.buttons["gearshape"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 10), "設定の入口が無い")
        gear.tap()
        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch), "購入画面の入口が無い")
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 10), "購入画面が開かない")
    }

    private func paywallOpens() -> Int { state()["paywallOpens"] as? Int ?? -1 }

    func testPlusFromOtherDevice() {
        func check(_ remote: String?, _ want: Bool, keep: Bool = true) {
            app?.terminate()
            launch(keep: keep, extra: remote.map { ["-SpiderRemote", $0] } ?? [])
            eventually("\(remote ?? "記録なし") で plus=\(want)", timeout: 20) { state()["plus"] as? Bool == want }
            print("PROBE other-device \(remote ?? "none") plus=\(want)")
        }
        func shot(_ name: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = name
            a.lifetime = .keepAlways
            add(a)
        }
        check(nil, false, keep: false)
        check("android:life", true)
        openPaywallFromSettings()
        XCTAssertTrue(app.staticTexts["TimeSpinner Plus が有効です。"].waitForExistence(timeout: 5), "購入画面に有効の札が無い")
        shot("remote_paywall")

        check(nil, false)
        check("android:-90000", false)
        check("android:-3600", true)
        check(nil, false)
        check("web:3600", true)
        check("web:-60", false)
        check("android:-90000,web:3600", true)
        app.buttons["gearshape"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["解放済み"].waitForExistence(timeout: 5), "設定の行が解放済みでない")
        shot("remote_settings")
    }

    func testPaywallLockExpiryKeepsSheetOpen() {
        defer { Loc.lang = "ja" }
        Loc.lang = "en"
        for i in 1...5 {
            launch(extra: ["-SpiderStorefront", "JPN", "-SpiderTestLockLimit", "4", "-SpiderTestBusy", "purchasing"])
            openPaywallFromSettings()
            sleep(7)
            XCTAssertTrue(pressEffect("閉じる"), "上限のあと閉じられない")
            let opens = paywallOpens()
            print("PROBE 上限の流れ \(i)回目 開いた回数=\(opens)")
            XCTAssertEqual(opens, 1, "\(i)回目：1回の操作で\(opens)回開いた")
            app.terminate()
        }
    }

    func testPurchaseFlowOpensOnce() throws {
        let session = try localStoreKit()
        defer {
            session.clearTransactions()
            Loc.lang = "ja"
        }
        Loc.lang = "en"
        var completed = 0
        var stalled = 0
        for i in 1...5 {
            session.clearTransactions()
            launch(extra: ["-SpiderStorefront", "JPN", "-SpiderTestLockLimit", "3600"])
            openPaywallFromSettings()
            tapBuyAndWaitForSheet().tap()
            let done = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
            let close = paywallBar.buttons.firstMatch
            var waited = 0
            while waited < 130, !done.exists, !close.isEnabled { sleep(2); waited += 2 }
            if done.exists {

                sleep(3)
                done.buttons.element(boundBy: 0).tap()
                eventually("\(i)回目：OK のあと購入画面が閉じる", timeout: 20) { !paywallBar.exists }
                completed += 1
                print("PROBE 購入の流れ \(i)回目 完了 開いた回数=\(paywallOpens()) plus=\(String(describing: state()["plus"]))")
            } else {
                XCTAssertTrue(close.isEnabled, "\(i)回目：完了の窓も出ず、上限を超えても閉じられない")
                print("PROBE 購入の流れ \(i)回目 Apple の処理が返らない \(waited)秒で Close有効=\(close.isEnabled)")
                XCTAssertTrue(pressEffect("閉じる"), "\(i)回目：上限のあと閉じられない")
                stalled += 1
                print("PROBE 購入の流れ \(i)回目 閉じた 開いた回数=\(paywallOpens())")
                print("PROBE ANGEL_KILL")
                sleep(6)
            }
            let opens = paywallOpens()
            XCTAssertEqual(opens, 1, "\(i)回目：1回の操作で\(opens)回開いた")
            app.terminate()
            sleep(3)
        }
        print("PROBE 購入の流れ 5回中 完了\(completed)回 Apple が返らない\(stalled)回")
    }

    func testPaywallIdleOperationsWork() {
        defer { Loc.lang = "ja" }
        Loc.lang = "en"
        for frame in [[], Self.seFrame] {
            for operation in Self.paywallOperations {
                openPaywall(busy: nil, frame: frame)
                let effect = pressEffect(operation)
                print("PROBE idle_\(frame.isEmpty ? "full" : "se") \(operation) 効いた=\(effect)")
                XCTAssertTrue(effect, "\(operation)が効かない")
                app.terminate()
            }
        }
    }

    func testMonthYearToggleSticks() {
        let only = ProcessInfo.processInfo.environment["SPIDER_UITEST_CASE"]
        struct Case { let kind: String; let from: Bool; let scope: String }
        var cases: [Case] = []

        for kind in ["単発", "終日", "毎週", "毎週の最初"] { for from in [true, false] {
            let scopes = kind == "毎週" ? ["Save for This Event Only", "Save for Future Events"] : kind == "毎週の最初" ? ["Save for Future Events"] : ["Save"]
            for scope in scopes { cases.append(Case(kind: kind, from: from, scope: scope)) }
        } }
        var bad: [String] = []
        let kinds = ProcessInfo.processInfo.environment["SPIDER_UITEST_KINDS"]?.components(separatedBy: ",")
        for c in cases where (only == nil || only == "\(c.kind)-\(c.from)-\(c.scope)") && (kinds == nil || kinds!.contains(c.kind)) {
            let label = "\(c.kind)・\(c.from ? "オン→オフ" : "オフ→オン")・\(c.scope)"
            var e: [String: Any] = ["title": "つき", "day": 0, "minute": 600, "length": 60, "monthYear": c.from]

            if c.kind == "単発" { e["minute"] = 1380; e["length"] = 50 }
            if c.kind == "終日" { e["allDay"] = true; e["minute"] = 0; e["length"] = 1440 }

            if c.kind == "毎週" { e["repeat"] = "weekly"; e["day"] = -7; e["minute"] = 1380; e["length"] = 50 }
            if c.kind == "毎週の最初" { e["repeat"] = "weekly"; e["day"] = 0; e["minute"] = 23 * 60 }
            launch(keep: false, seed: [e], defaults: ["scale": "day"])
            sleep(2)
            func values() -> [Bool] { events().filter { $0["title"] as? String == "つき" }.compactMap { $0["monthYear"] as? Bool } }

            func openSwitch() -> XCUIElement {
                openFromList("つき")
                let sw = app.switches["EventShow.month"].firstMatch
                for _ in 0..<6 where !(sw.exists && sw.frame.maxY < app.frame.height - 140) { app.swipeUp() }

                sleep(1)
                return sw
            }
            let sw = openSwitch()
            let before = sw.switchOn
            if !sw.exists { print("PROBE \(label) チェックの行が無い") }
            print("PROBE \(label) 押す前=\(String(describing: before)) 枠=\(sw.frame) 押せる=\(sw.isHittable)")
            let pre = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); pre.name = "mx_before"; pre.lifetime = .keepAlways; add(pre)

            for _ in 0..<3 where sw.switchOn == before {
                sw.tapKnob()
                sleep(1)
            }
            let post = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); post.name = "mx_after"; post.lifetime = .keepAlways; add(post)
            eventually("\(label)：画面のチェックが切り替わる") { sw.switchOn != before }
            XCTAssertTrue(tapIfExists(button("Save")))
            if c.scope != "Save" { XCTAssertTrue(tapIfExists(app.buttons[L(c.scope)].firstMatch), "\(label)：\(c.scope) が無い") }
            sleep(1); let v1 = values()
            sleep(3); let v2 = values()
            let sw2 = openSwitch(); let v3 = sw2.switchOn
            button("Cancel").tap(); sleep(1)
            app.terminate()
            launch(keep: true, defaults: ["scale": "day"]); sleep(2)
            let v4 = values()

            var v5: [Bool] = v4
            if c.kind != "終日", let item = wheel().first(where: { $0["title"] as? String == "つき" }), let x = item["x"] as? Double, let y = item["y"] as? Double {
                let p = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
                p.press(forDuration: 0.8, thenDragTo: p.withOffset(CGVector(dx: 25, dy: 25)))
                sleep(2)
                v5 = values()
            }
            let want = !c.from

            let ok1 = c.scope == "Save for This Event Only" ? v1.contains(want) && v1.contains(c.from) : v1.allSatisfy { $0 == want } || (c.scope == "Save for Future Events" && v1.contains(want))
            let line = "PROBE \(label) 直後=\(v1) 3秒後=\(v2) 開き直し=\(String(describing: v3)) 起動し直し=\(v4) 引いた後=\(v5)"
            print(line)

            let revived = v5.filter { $0 == c.from }.count > v4.filter { $0 == c.from }.count
            if !ok1 || v2 != v1 || v4 != v1 || v3 != want || revived { bad.append(line) }
            app.terminate()
        }
        for l in bad { print("NG " + l) }
        XCTAssertTrue(bad.isEmpty, "戻った組み合わせ \(bad.count) 件")
    }

    func testDaySwitch() {

        launch(seed: [["title": "ひる", "day": 0, "minute": 1380, "length": 50, "monthYear": true]], defaults: ["scale": "day"])
        sleep(2)
        print("PROBE 日間の試験 最初 scale=\(String(describing: state()["scale"])) 円=\(wheel().compactMap { $0["title"] as? String }) 一覧=\(list().compactMap { $0["title"] as? String }) 予定=\(events().compactMap { $0["title"] as? String })")
        eventually("最初は日間の円に出ている") { wheel().contains { $0["title"] as? String == "ひる" } }
        openFromList("ひる")
        let day = app.switches["EventShow.day"].firstMatch, month = app.switches["EventShow.month"].firstMatch, year = app.switches["EventShow.year"].firstMatch
        for _ in 0..<6 where !(year.exists && year.frame.maxY < app.frame.height - 140) { app.swipeUp() }
        sleep(1)
        XCTAssertTrue(day.waitForExistence(timeout: 5), "日間に表示の行が無い")
        print("PROBE 日間のスイッチ 最初 日間=\(day.switchOn) 月間=\(month.switchOn) 年間=\(year.switchOn) 並び y=\(Int(day.frame.midY)),\(Int(month.frame.midY)),\(Int(year.frame.midY))")
        XCTAssertTrue(day.switchOn && month.switchOn && year.switchOn, "最初の値が違う")
        XCTAssertTrue(day.frame.midY < month.frame.midY && month.frame.midY < year.frame.midY, "並びが日間・月間・年間でない")
        for _ in 0..<3 where day.switchOn { day.tapKnob(); sleep(1) }
        eventually("日間がオフになる") { !day.switchOn }
        for _ in 0..<3 where year.switchOn { year.tapKnob(); sleep(1) }
        eventually("年間がオフになる") { !year.switchOn }

        XCTAssertFalse(month.isEnabled, "最後の1つ（月間）が押せてしまう")
        month.tapKnob(); sleep(1)
        XCTAssertTrue(month.switchOn, "最後の1つがオフになった")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); shot.name = "day_switch"; shot.lifetime = .keepAlways; add(shot)
        XCTAssertTrue(tapIfExists(button("Save")), "保存が無い")
        sleep(2)
        let e = events().first { $0["title"] as? String == "ひる" }
        print("PROBE 日間オフで保存 day=\(String(describing: e?["showDay"])) monthYear=\(String(describing: e?["monthYear"])) year=\(String(describing: e?["year"])) 日間の円=\(wheel().compactMap { $0["title"] as? String })")
        XCTAssertEqual(e?["showDay"] as? Bool, false, "日間がオフで保存されていない")
        XCTAssertEqual(e?["monthYear"] as? Bool, true, "月間がオンで保存されていない")
        XCTAssertFalse(wheel().contains { $0["title"] as? String == "ひる" }, "日間の円に出ている")

        app.terminate()
        launch(keep: true, defaults: ["scale": "month"]); sleep(2)
        print("PROBE 起動し直し 月間の円=\(wheel().compactMap { $0["title"] as? String })")
        XCTAssertTrue(wheel().contains { $0["title"] as? String == "ひる" }, "月間の円に出ていない")
        app.terminate()
    }

    func testVisibilityDefaults() {
        for (scale, wantMonth, wantYear) in [("day", false, false), ("month", true, false), ("year", true, true)] {
            launch(defaults: ["scale": scale])
            openPanel()
            XCTAssertTrue(tapIfExists(button("New Event")), "\(scale)：新規予定が無い")
            let month = app.switches["EventShow.month"].firstMatch, year = app.switches["EventShow.year"].firstMatch
            for _ in 0..<6 where !(year.exists && year.frame.maxY < app.frame.height - 140) { app.swipeUp() }
            XCTAssertTrue(month.waitForExistence(timeout: 5) && year.exists, "\(scale)：チェックの行が無い")

            let day = app.switches["EventShow.day"].firstMatch
            XCTAssertTrue(day.exists && day.switchOn, "\(scale)：日間の最初の値がオンでない")
            XCTAssertEqual(day.isEnabled, scale != "day", "\(scale)：最後の1つの決まりが違う（日間が押せるか）")
            print("PROBE 最初のチェック \(scale) 月間=\(month.switchOn) 年間=\(year.switchOn)")
            XCTAssertEqual(month.switchOn, wantMonth, "\(scale)：月間の最初のチェックが違う")
            XCTAssertEqual(year.switchOn, wantYear, "\(scale)：年間の最初のチェックが違う")
            if scale == "year" {

                year.tapKnob()
                eventually("年間のチェックが外れる") { !year.switchOn }
                app.swipeDown(); app.swipeDown()
                let title = app.textFields["Title"].firstMatch
                if title.waitForExistence(timeout: 3) { title.tap(); title.typeText("ねん") }
                XCTAssertTrue(tapIfExists(button("Save")), "保存が無い")
                eventually("保存した予定ができる") { events().contains { ($0["title"] as? String ?? "").hasPrefix("ねん") } }
                let e = events().first { ($0["title"] as? String ?? "").hasPrefix("ねん") }
                print("PROBE 年間だけ外して保存 monthYear=\(String(describing: e?["monthYear"])) year=\(String(describing: e?["year"]))")
                XCTAssertEqual(e?["monthYear"] as? Bool, true, "月間に出ない")
                XCTAssertEqual(e?["year"] as? Bool, false, "年間に出ている")
            } else {
                button("Cancel").tap()
            }
            app.terminate()
        }
    }

    func testSelectedWedgeKeepsEdits() {

        for from in [true] {

            launch(extra: ["-SpiderShotOpen", "select"], seed: [["title": "つき", "day": 0, "length": 3 * 1440, "allDay": true, "monthYear": from]], defaults: ["scale": "month"])
            sleep(3)
            func ev() -> [String: Any]? { events().first { ($0["title"] as? String ?? "").hasPrefix("つき") } }
            let dbg = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); dbg.name = "sel_debug_\(from)"; dbg.lifetime = .keepAlways; add(dbg)
            print("PROBE 選択=\(String(describing: state()["selected"])) 円=\(wheel().map { $0["title"] ?? "" })")
            eventually("扇が選ばれる") { (state()["selected"] as? String) != nil }
            guard let item = wheel().first(where: { $0["title"] as? String == "つき" }), let x = item["x"] as? Double, let y = item["y"] as? Double else { XCTFail("扇が無い"); continue }
            let point = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
            openFromList("つき")
            let sw = app.switches["EventShow.month"].firstMatch
            for _ in 0..<6 where !(sw.exists && sw.frame.maxY < app.frame.height - 140) { app.swipeUp() }
            let before = sw.switchOn
            sw.tapKnob()
            eventually("月間のチェックが切り替わる") { sw.switchOn != before }
            XCTAssertTrue(tapIfExists(button("Save")))
            sleep(2)
            XCTAssertEqual(ev()?["monthYear"] as? Bool, !from, "保存の直後に違う")
            XCTAssertNotNil(state()["selected"] as? String, "保存のあと選んだ状態が外れた（この確かめが成り立たない）")

            point.press(forDuration: 0.05, thenDragTo: point.withOffset(CGVector(dx: 30, dy: 30)))
            sleep(2)
            let after = ev()
            print("PROBE 元=\(from) 引いた後=\(String(describing: after?["monthYear"])) 開始=\(String(describing: after?["start"]))")
            XCTAssertEqual(after?["monthYear"] as? Bool, !from, "元=\(from)：選んだ扇を引いたら「月間に表示」が戻った")
            app.terminate()
        }
    }

    func testHideViews() {
        launch(defaults: ["scale": "month"])
        func openViews() {
            button("Settings").tap()
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Views to Show"))).firstMatch
            for _ in 0..<5 where !(row.exists && row.isHittable) { app.swipeUp() }
            sleep(1); row.tap()
            XCTAssertTrue(app.navigationBars[L("Views to Show")].waitForExistence(timeout: 5), "表示する期間の画面が出ない")
        }
        func flip(_ name: String) {
            let sw = app.switches[L(name)].firstMatch
            XCTAssertTrue(sw.waitForExistence(timeout: 3), "\(name) のスイッチが無い")
            let before = sw.value as? String
            sw.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            eventually("\(name) が切り替わる") { (sw.value as? String) != before }
        }
        func close() { app.navigationBars.buttons.firstMatch.tap(); sleep(1); button("Done").tap(); sleep(2) }
        func pageLeft() {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.42)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.42)))
            sleep(2)
        }

        openViews()
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "views_all"; a.lifetime = .keepAlways; add(a)
        flip("Month View")
        let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); b.name = "views_nomonth"; b.lifetime = .keepAlways; add(b)
        close()
        XCTAssertEqual(state()["scale"] as? String, "day", "月間を見ていたのに日間へ移らない")
        XCTAssertFalse(app.buttons[L("Month View")].exists, "上のタブに月間が残っている")
        XCTAssertTrue(app.buttons[L("Year View")].exists && app.buttons[L("Day View")].exists, "年間か日間が消えた")
        let c = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); c.name = "tabs_nomonth"; c.lifetime = .keepAlways; add(c)
        pageLeft()
        XCTAssertEqual(state()["scale"] as? String, "year", "日間から左へ払っても年間にならない（月間を飛ばしていない）")

        openViews()
        flip("Year View")
        XCTAssertFalse(app.switches[L("Day View")].firstMatch.isEnabled, "最後の1つがオフにできてしまう")
        let d = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); d.name = "views_dayonly"; d.lifetime = .keepAlways; add(d)
        close()
        XCTAssertEqual(state()["scale"] as? String, "day")
        pageLeft()
        XCTAssertEqual(state()["scale"] as? String, "day", "表示する期間が1つなのに払うと替わった")

        app.terminate()
        launch(keep: true)
        sleep(2)
        XCTAssertFalse(app.buttons[L("Year View")].exists || app.buttons[L("Month View")].exists, "起動し直すと消した期間が戻った")
        let e = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); e.name = "tabs_dayonly"; e.lifetime = .keepAlways; add(e)
    }

    func testShootHelpStats() {
        launch(extra: ["-SpiderShotOpen", "settings"])
        sleep(3)
        let how = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("How to Use"))).firstMatch
        for _ in 0..<4 where !how.isHittable { app.swipeUp() }
        how.tap()
        let topic = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("See statistics"))).firstMatch
        for _ in 0..<5 where !topic.isHittable { app.swipeUp() }
        topic.tap(); sleep(2)
        XCTAssertFalse(app.staticTexts["Tap ① the Stats button at the bottom left."].exists, "英語のまま")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "help_stats"; a.lifetime = .keepAlways; add(a)
    }

    func testShootOverlapSetting() {

        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        let names: [String: [String]] = [
            "ja": ["予定を重ねた時", "選択肢を出す", "並列に追加", "上書きで追加"],
            "en": ["Event Overlap", "Show Choices", "Add Side by Side", "Add by Overwriting"],
            "ko": ["일정을 겹쳤을 때", "선택지 표시", "나란히 추가", "덮어써서 추가"],
            "zh-Hans": ["叠加日程时", "显示选项", "并列添加", "覆盖添加"],
            "zh-Hant": ["疊加行程時", "顯示選項", "並列新增", "覆蓋新增"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderShotOpen", "settings"] + se)
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", n[0])).firstMatch

        let list = app.collectionViews.firstMatch
        for _ in 0..<6 where !row.isHittable { (list.exists ? list : app).swipeUp(); sleep(1) }
        XCTAssertTrue(row.isHittable, "行が無い")
        XCTAssertTrue(row.label.hasSuffix(n[1]), "一覧の行の値が選択肢を出すでない：\(row.label)")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "overlap_settings_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        row.tap()
        XCTAssertTrue(app.navigationBars[n[0]].waitForExistence(timeout: 5), "中の見出しが新しい名前でない")
        for c in n[1...] { XCTAssertTrue(app.buttons[c].firstMatch.exists, "中に \(c) の行が無い") }
        XCTAssertTrue(app.buttons[n[1]].firstMatch.isSelected, "初めに選択肢を出すが選ばれていない")
        let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); b.name = "overlap_inside_\(kind)_\(lang)"; b.lifetime = .keepAlways; add(b)
        app.swipeUp(); sleep(1)
        let c = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); c.name = "overlap_inside2_\(kind)_\(lang)"; c.lifetime = .keepAlways; add(c)
    }

    func testShootDecidedHelp() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"

        let names: [String: [String]] = [
            "ja": ["カレンダー連携", "この設定について", "よくある質問", "月間・年間の円に予定が表示されない", "円を現在の年・月・日に素早く戻したい", "年間の円に来年の予定が表示されない"],
            "en": ["Calendar Integration", "About This Setting", "Help", "Events do not appear in the Monthly or Yearly view", "I want to quickly return the wheel to the current year, month and day", "Next year’s events do not appear in the year wheel"],
            "ko": ["캘린더 연동", "이 설정에 대하여", "자주 묻는 질문", "월간·연간 원에 일정이 표시되지 않음", "원을 현재의 연·월·일로 빨리 되돌리고 싶음", "연간 원에 내년 일정이 표시되지 않음"],
            "zh-Hans": ["日历联动", "关于此设置", "常见问题", "月视图和年视图中不显示日程", "想让圆盘快速回到当前的年、月、日", "年视图圆盘中不显示明年的日程"],
            "zh-Hant": ["行事曆連動", "關於此設定", "常見問題", "月檢視和年檢視中不顯示行程", "想讓圓盤快速回到目前的年、月、日", "年檢視圓盤中不顯示明年的行程"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        let base = ["-AppleLanguages", "(\(lang), ja)", "-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderPlus", "YES"] + se
        func snap(_ name: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(name)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
        func openSettingsRow(_ title: String) {
            launch(extra: base + ["-SpiderShotOpen", "settings"])
            sleep(3)
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
            let list = app.collectionViews.firstMatch
            for _ in 0..<8 where !row.isHittable { (list.exists ? list : app).swipeUp(); sleep(1) }
            XCTAssertTrue(row.isHittable, "\(title) の行が無い")
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
            sleep(2)
        }

        for (i, name) in ["import", "write"].enumerated() {
            openSettingsRow(n[0])
            let about = app.buttons.matching(NSPredicate(format: "label == %@", n[1])).element(boundBy: i)
            XCTAssertTrue(about.waitForExistence(timeout: 5), "\(name)：この設定についての行が無い")
            about.tap(); sleep(2)
            snap("cal_\(name)_1")
            app.swipeUp(); sleep(1)
            snap("cal_\(name)_2")
            app.terminate()
        }

        openSettingsRow(n[2])
        for (i, q) in n[3...5].enumerated() {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", q)).firstMatch
            for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow); sleep(1) }
            XCTAssertTrue(row.isHittable, "よくある質問に「\(q)」が無い")
            row.tap(); sleep(1)
            snap("faq_\(i + 1)")
        }
        app.terminate()

        launch(extra: base + ["-SpiderShotOpen", "edit"], defaults: ["scale": "month"])
        sleep(3)
        let about = app.buttons.matching(NSPredicate(format: "label == %@", n[1])).firstMatch
        for _ in 0..<6 where !(about.exists && about.isHittable) { app.swipeUp(); sleep(1) }
        XCTAssertTrue(about.isHittable, "予定の編集に、この設定についての行が無い")
        about.tap(); sleep(3)
        snap("guide4_1")
        for i in 2...4 { app.swipeUp(velocity: .slow); sleep(1); snap("guide4_\(i)") }
        app.terminate()
    }

    func testShootDisplayHelp() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        let names: [String: [String]] = [
            "ja": ["過去の期間を灰色表示", "表示するカレンダー", "背景と文字盤の色", "この設定について"],
            "en": ["Show Past Periods in Gray", "Calendars to Show", "Background and Dial Colors", "About This Setting"],
            "ko": ["지난 기간을 회색으로 표시", "표시할 캘린더", "배경과 시계판 색상", "이 설정에 대하여"],
            "zh-Hans": ["将过去的时段显示为灰色", "要显示的日历", "背景与表盘颜色", "关于此设置"],
            "zh-Hant": ["將過去的時段顯示為灰色", "要顯示的日曆", "背景與錶盤顏色", "關於此設定"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        func snap(_ name: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(name)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
        func open(_ title: String) {
            launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderShotOpen", "settings"] + se)
            sleep(3)
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
            let list = app.collectionViews.firstMatch
            for _ in 0..<6 where !row.isHittable { (list.exists ? list : app).swipeUp(); sleep(1) }
            XCTAssertTrue(row.isHittable, "\(title) の行が無い")
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "\(title) の画面が出ない")
            sleep(1)
        }

        open(n[0])
        XCTAssertTrue(app.switches[n[0]].firstMatch.exists, "過ぎた日を暗くするのスイッチが無い")
        snap("dim_page1")
        app.swipeUp(); sleep(1)
        snap("dim_page2")
        app.swipeUp(); sleep(1)
        snap("dim_page3")

        open(n[1])

        XCTAssertGreaterThanOrEqual(app.switches.count, 3, "表示する期間のスイッチが3つ無い")
        snap("views_page1")
        app.swipeUp(); sleep(1)
        snap("views_page2")

        open(n[2])
        snap("colors_page")
        let black = app.buttons.matching(NSPredicate(format: "label IN %@", ["ブラック", "Black", "검은색", "黑色"])).firstMatch
        XCTAssertTrue(black.waitForExistence(timeout: 3), "ブラックの丸が無い")
        black.tap()
        XCTAssertTrue(app.staticTexts["TimeSpinner Plus"].firstMatch.waitForExistence(timeout: 5), "色を押しても購入画面が開かない")
        snap("colors_paywall")
    }

    func testShootPaywallDisplay() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        func snap(_ n: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(n)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }

        let legacy = env["SPIDER_SHOT_LEGACY"] == "1"
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderStorefront", "JPN", "-SpiderShotOpen", "settings",
                       "-SpiderDisplayLegacy", legacy ? "YES" : "NO", "-SpiderFitLog", "YES"] + se)
        sleep(3)
        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch), "購入画面の入口が無い")
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 5), "購入画面が開かない")
        sleep(2)
        snap(legacy ? "pw_legacy_top" : "pw_display_top")

        let first = app.staticTexts[lang == "ja" ? "広告なし" : "No Ads"].firstMatch, second = app.staticTexts[lang == "ja" ? "ウィジェット" : "Widget"].firstMatch
        if first.exists, second.exists {
            print("PROBE 元の札 \(kind) 広告なし=\(first.frame) ウィジェット=\(second.frame) 並べ方=\(abs(first.frame.midY - second.frame.midY) < 4 ? "2列" : "1列")")
        }
        if legacy {
            XCTAssertEqual(app.staticTexts.matching(identifier: "paywall.feature.display").count, 0, "前からの人に表示設定の札が出た")
            return
        }

        let tiles = app.staticTexts.matching(identifier: "paywall.feature.display")
        let cards = app.staticTexts.matching(identifier: "paywall.preview.display")
        print("PROBE 札 \(tiles.count) 個 \((0..<tiles.count).map { tiles.element(boundBy: $0).label })")
        print("PROBE 見本の字 \(cards.count) 個 \((0..<cards.count).map { cards.element(boundBy: $0).label })")
        XCTAssertEqual(tiles.count, 5, "表示設定の札が5つ無い")
        let h = app.frame.height

        let visBottom: CGFloat = se.isEmpty ? h - 60 : 62 + 647 - 30

        let last = tiles.element(boundBy: 4)
        for _ in 0..<8 where last.frame.maxY > visBottom { app.swipeUp(velocity: .slow) }
        snap("pw_display_tiles")

        let firstCard = cards.element(boundBy: 0)
        for _ in 0..<8 where firstCard.frame.midY > visBottom - 150 { app.swipeUp(velocity: .slow) }
        let lastCard = cards.allElementsBoundByIndex.last { $0.label != "" } ?? firstCard
        var n = 0
        var lastX: CGFloat = .greatestFiniteMagnitude

        while n < 28 {
            let y = firstCard.frame.midY / h + 0.08
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: y)).press(forDuration: 0.3, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: y)), withVelocity: .slow, thenHoldForDuration: 0.3)
            n += 1
            sleep(1)
            snap("pw_display_preview_\(n)")

            let x = lastCard.frame.minX
            if abs(x - lastX) < 1 { break }
            lastX = x
        }
        print("PROBE 列を送った回数 \(n) 最後の見本の見出し \(lastCard.label) \(lastCard.frame)")
    }

    func testShootRollSample() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        let names = ["ja": "過ぎた部分に次の期間を表示", "en": "Show Next in Passed Time", "ko": "지난 부분에 다음 기간 표시", "zh-Hans": "在已过部分显示下一期间", "zh-Hant": "在已過部分顯示下一期間"]
        guard let title = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderShotOpen", "settings"] + se)
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        let list = app.collectionViews.firstMatch
        for _ in 0..<8 where !row.isHittable { list.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.isHittable, "\(title) の行が無い")
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "\(title) の画面が出ない")

        for i in 1...4 {
            app.swipeUp(velocity: .slow); sleep(1)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "roll_sample\(i)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
    }

    func testDimPastAlertForWeek() {
        launch(extra: ["-SpiderPlus", "YES", "-SpiderShotOpen", "settings"],
               defaults: ["display.rollOn.week": true, "display.rollTo.week": 0])
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Dim Past Days"))).firstMatch
        for _ in 0..<8 where !row.isHittable { app.collectionViews.firstMatch.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.isHittable, "灰色表示の行が無い")
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
        let sw = app.switches[L("Dim Past Days")].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 5), "スイッチが無い")
        for _ in 0..<3 where !app.alerts.firstMatch.exists {
            let knob = sw.switches.firstMatch
            (knob.exists ? knob : sw).tap()
            _ = app.alerts.firstMatch.waitForExistence(timeout: 3)
        }
        XCTAssertTrue(app.alerts.firstMatch.exists, "週間が現在までなのに知らせが出ない")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "dim_alert_week"; a.lifetime = .keepAlways; add(a)
    }

    func testShootGuideRoll() {
        let lang = ProcessInfo.processInfo.environment["SPIDER_SHOT_LANG"] ?? "ja"
        let names = ["ja": "過ぎた部分に次の期間を表示", "en": "Show Next in Passed Time", "ko": "지난 부분에 다음 기간 표시", "zh-Hans": "在已过部分显示下一期间", "zh-Hant": "在已過部分顯示下一期間"]
        guard let title = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderDemo", "YES", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"],
               defaults: ["display.rollOn.year": true, "display.rollTo.year": 8, "display.rollOn.month": true, "display.rollTo.month": 15,
                          "display.rollOn.week": true, "display.rollTo.week": 3, "display.rollOn.day": true, "display.rollTo.day": 3])
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        let list = app.collectionViews.firstMatch
        for _ in 0..<8 where !row.isHittable { list.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.isHittable, "\(title) の行が無い")
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "\(title) の画面が出ない")
        sleep(2)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "app_roll_\(lang)"; a.lifetime = .keepAlways; add(a)
    }

    func testShootGuideSettingsDisplay() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        let names = ["ja": "表示するカレンダー", "en": "Calendars to Show", "ko": "표시할 캘린더", "zh-Hans": "要显示的日历", "zh-Hant": "要顯示的日曆"]
        guard let last = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderDemo", "YES", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"])
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", last)).firstMatch
        let list = app.collectionViews.firstMatch
        let h = app.frame.height

        for _ in 0..<10 {
            let bottom = row.exists ? row.frame.maxY : h + 250
            let over = bottom - (h - 90)
            if abs(over) < 12 { break }
            let step = max(-300, min(300, over))
            let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -step)), withVelocity: .slow, thenHoldForDuration: 0.4)
        }
        XCTAssertTrue(row.exists && abs(row.frame.maxY - (h - 90)) < 40, "表示する期間の行を決めた位置に置けない")
        sleep(1)
        print("PROBE 使い方の元 \(lang) 最後の行=\(row.frame)")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "guide_settings_disp_\(lang)"; a.lifetime = .keepAlways; add(a)
    }

    func testShootViewsRow() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        let names = ["ja": "表示するカレンダー", "en": "Calendars to Show", "ko": "표시할 캘린더", "zh-Hans": "要显示的日历", "zh-Hant": "要顯示的日曆"]
        guard let name = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        func snap(_ n: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(n)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"] + se)
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        let visBottom: CGFloat = se.isEmpty ? app.frame.height - 80 : 62 + 647 - 40
        for _ in 0..<8 where !(row.exists && row.frame.maxY < visBottom && row.frame.minY > 150) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -200)), withVelocity: .slow, thenHoldForDuration: 0.4)
        }
        XCTAssertTrue(row.exists, "設定に \(name) の行が無い")
        sleep(1)
        print("PROBE 設定の行 \(kind) \(lang) 名前=\(row.label) 枠=\(row.frame)")
        snap("viewsrow_list")
        row.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5), "中の画面の題が \(name) でない")
        sleep(1)
        snap("viewsrow_page")
    }

    func testShootCalendarPickerRow() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        func snap(_ n: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(n)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"] + se, defaults: ["calendar.phone": true])
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Calendar Integration"))).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "連携の行が無い")
        row.tap()
        XCTAssertTrue(app.switches[L("Calendar Import")].firstMatch.waitForExistence(timeout: 5), "連携の画面に入れない")
        sleep(1)
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Calendars to Show"))).firstMatch
        print("PROBE 連携の中の行 \(kind) \(lang) 有る=\(picker.exists) 名前=\(picker.exists ? picker.label : "-") 読み込みのスイッチ=\(app.switches[L("Calendar Import")].firstMatch.value ?? "-")")
        snap("calpick_page")
        XCTAssertTrue(picker.exists, "連携の画面に \(L("Calendars to Show")) の行が無い")
    }

    func testShootPaywallList() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        func snap(_ n: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(n)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderStorefront", "JPN", "-SpiderShotOpen", "settings", "-SpiderDisplayLegacy", "NO"] + se)
        sleep(3)
        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch), "購入画面の入口が無い")
        XCTAssertTrue(paywallBar.waitForExistence(timeout: 5), "購入画面が開かない")
        sleep(2)
        let rows = app.staticTexts.matching(identifier: "paywall.feature.display")
        XCTAssertEqual(rows.count, 5, "表示設定の行が5つ無い")
        snap("pwlist_top")

        let last = rows.element(boundBy: 4)
        let h = app.frame.height
        let visBottom: CGFloat = se.isEmpty ? h - 80 : 62 + 647 - 40
        for _ in 0..<6 {
            let over = last.frame.maxY - visBottom
            if over < 4 { break }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -min(over + 30, 300))), withVelocity: .slow, thenHoldForDuration: 0.4)
        }
        sleep(1)
        print("PROBE 購入画面の並び \(kind) \(lang) 行=\((0..<rows.count).map { rows.element(boundBy: $0).frame.height }) 最後の行=\(last.frame)")
        snap("pwlist_end")
    }

    func testShootGuideTagTopics() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"

        let names: [String: [String]] = [
            "ja": ["アプリの使い方", "タグの作成", "タグの編集・削除"],
            "en": ["How to Use", "Create a tag", "Edit or delete a tag"],
            "ko": ["사용 방법", "태그 생성", "태그 편집·삭제"],
            "zh-Hans": ["使用方法", "创建标签", "编辑或删除标签"],
            "zh-Hant": ["使用方法", "建立標籤", "編輯或刪除標籤"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"] + se)
        sleep(3)
        let link = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", n[0])).firstMatch
        for _ in 0..<5 where !(link.exists && link.isHittable) { app.swipeUp() }
        XCTAssertTrue(tapIfExists(link), "\(n[0]) の行が無い")
        for (i, item) in n.dropFirst().enumerated() {
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", item)).firstMatch
            for _ in 0..<8 where !(row.waitForExistence(timeout: 1) && row.isHittable) { app.swipeUp() }
            XCTAssertTrue(tapIfExists(row), "\(item) の節が無い")

            let top = app.frame.minY + 150
            for _ in 0..<6 {
                let over = row.frame.minY - top
                if abs(over) < 14 { break }
                let step = max(-320, min(320, over))
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -step)), withVelocity: .slow, thenHoldForDuration: 0.4)
            }
            sleep(1)
            print("PROBE 使い方のタグの節 \(i) \(lang) \(kind) 行=\(row.frame) 絵の数=\(app.images.count)")
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "guide_tag_topic\(i)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)

            _ = tapIfExists(row)
            sleep(1)
        }
        app.terminate()
    }

    func testShootGuideImages() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"

        let names: [String: [String]] = [
            "ja": ["アプリの使い方", "表示の設定", "よくある質問", "過去の期間が灰色で表示されない"],
            "en": ["How to Use", "Display settings", "Help", "Past periods are not shown in gray"],
            "ko": ["사용 방법", "표시 설정", "자주 묻는 질문", "지난 기간이 회색으로 표시되지 않음"],
            "zh-Hans": ["使用方法", "显示设置", "常见问题", "过去的时段没有显示为灰色"],
            "zh-Hant": ["使用方法", "顯示設定", "常見問題", "過去的時段沒有顯示為灰色"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"] + se)
        sleep(3)

        func openAndShoot(_ page: String, _ item: String, _ name: String) {
            let link = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", page)).firstMatch
            for _ in 0..<5 where !(link.exists && link.isHittable) { app.swipeUp() }
            XCTAssertTrue(tapIfExists(link), "\(page) の行が無い")
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", item)).firstMatch
            for _ in 0..<8 where !(row.waitForExistence(timeout: 1) && row.isHittable) { app.swipeUp() }
            XCTAssertTrue(tapIfExists(row), "\(item) の行が無い")
            let top = app.frame.minY + 150
            for _ in 0..<6 {
                let over = row.frame.minY - top
                if abs(over) < 14 { break }
                let step = max(-320, min(320, over))
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -step)), withVelocity: .slow, thenHoldForDuration: 0.4)
            }
            sleep(1)
            print("PROBE 使い方の絵 \(name) \(lang) 行=\(row.frame) 絵=\(app.images.allElementsBoundByIndex.map(\.frame))")
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(name)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
            app.navigationBars.buttons.element(boundBy: 0).tap()
            sleep(1)
        }
        openAndShoot(n[0], n[1], "gi_guide")
        openAndShoot(n[2], n[3], "gi_help")
    }

    func testShootGuideTopics() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"
        func snap(_ name: String) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(name)_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        }
        func items(_ key: String) -> [(String, Int)] {
            (env[key] ?? "").split(separator: "|").map { part in
                let p = part.split(separator: "#")
                return (String(p[0]), p.count > 1 ? Int(p[1]) ?? 1 : 1)
            }
        }
        launch(extra: ["-AppleLanguages", "(\(lang), ja)", "-SpiderPlus", "YES", "-SpiderShotOpen", "settings"] + se)
        sleep(3)
        func shoot(_ page: String, _ list: [(String, Int)], _ tag: String) {
            for (i, (item, count)) in list.enumerated() {
                let link = app.buttons.matching(begins(page)).firstMatch
                for _ in 0..<5 where !(link.exists && link.isHittable) { app.swipeUp() }
                XCTAssertTrue(tapIfExists(link), "\(page) の行が無い")
                let row = app.buttons.matching(begins(item)).firstMatch
                for _ in 0..<8 where !(row.waitForExistence(timeout: 1) && row.isHittable) { app.swipeUp() }
                XCTAssertTrue(tapIfExists(row), "\(item) の行が無い")
                let top = app.frame.minY + 150
                for _ in 0..<6 {
                    let over = row.frame.minY - top
                    if abs(over) < 14 { break }
                    let step = max(-320, min(320, over))
                    let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                    start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -step)), withVelocity: .slow, thenHoldForDuration: 0.4)
                }
                sleep(1)
                print("PROBE 節 \(tag)\(i + 1) \(lang) \(item) 絵=\(app.images.count)")
                snap("\(tag)\(i + 1)_1")
                if count > 1 { for k in 2...count { app.swipeUp(velocity: .slow); sleep(1); snap("\(tag)\(i + 1)_\(k)") } }
                app.navigationBars.buttons.element(boundBy: 0).tap()
                sleep(1)
            }
        }
        shoot(env["SPIDER_SHOT_GUIDE"] ?? "", items("SPIDER_SHOT_TOPICS"), "gt")

        shoot(env["SPIDER_SHOT_WGUIDE"] ?? "", items("SPIDER_SHOT_WTOPICS"), "gw")
        shoot(env["SPIDER_SHOT_FAQPAGE"] ?? "", items("SPIDER_SHOT_FAQS"), "gf")
    }

    func testUpdateNotice13() {
        let env = ProcessInfo.processInfo.environment
        let lang = env["SPIDER_SHOT_LANG"] ?? "ja"

        let names: [String: [String]] = [
            "ja": ["新しくなりました", "予定を重ねた時", "割り込みで追加", "ウィジェット", "設定を開く"],
            "en": ["What’s New", "Event Overlap", "Cut In", "Widget", "Open Settings"],
            "ko": ["새로워졌습니다", "일정을 겹쳤을 때", "끼워 넣어 추가", "위젯", "설정 열기"],
            "zh-Hans": ["新功能", "叠加日程时", "插入添加", "小组件", "打开设置"],
            "zh-Hant": ["新功能", "疊加行程時", "插入新增", "小工具", "打開設定"],
        ]
        guard let n = names[lang] else { return XCTFail("言語 \(lang) の名前が無い") }
        Loc.lang = lang
        defer { Loc.lang = "ja" }
        let se = env["SPIDER_SHOT_SE"] == "1" ? ["-SpiderFrameW", "375", "-SpiderFrameH", "647"] : []
        let kind = se.isEmpty ? "full" : "se"

        let shown = ["-AppleLanguages", "(\(lang), ja)", "-SpiderPlus", "YES"] + se
        launch(extra: shown, defaults: ["update.notice.lastVersion": "1.2"], env: ["SPIDER_UITEST_ADS": "1"])
        let title = app.staticTexts[n[0]]
        XCTAssertTrue(title.waitForExistence(timeout: 25), "お知らせが出ない")
        sleep(1)
        for t in n[1...3] { XCTAssertTrue(app.staticTexts[t].exists, "お知らせに \(t) が無い") }
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "notice13_\(kind)_\(lang)"; a.lifetime = .keepAlways; add(a)
        let open = app.buttons[n[4]].firstMatch
        XCTAssertTrue(open.isHittable, "設定を開くが押せない")
        open.tap()
        XCTAssertTrue(app.navigationBars[n[1]].waitForExistence(timeout: 8), "設定を開くで「予定を重ねた時」の画面が開かない")
        XCTAssertFalse(title.exists, "設定を開いたあともお知らせが残っている")
        sleep(1)
        let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); b.name = "notice13_open_\(kind)_\(lang)"; b.lifetime = .keepAlways; add(b)

        app.terminate()
        launch(keep: true, extra: shown, env: ["SPIDER_UITEST_ADS": "1"])
        XCTAssertFalse(app.staticTexts[n[0]].waitForExistence(timeout: 12), "開き直したらお知らせがもう一度出た")
    }

    func testShootWidthSpots() {
        defer { Loc.lang = "ja" }
        let env = ProcessInfo.processInfo.environment
        let frames = (env["SPIDER_UITEST_FRAMES"] ?? "320x568,375x667").components(separatedBy: ",").map { $0.components(separatedBy: "x") }
        let sizes = env["SPIDER_UITEST_SIZES"]?.components(separatedBy: ",") ?? ["L", "XXXL", "AccessibilityXL"]
        let langs = env["SPIDER_UITEST_LANGS"]?.components(separatedBy: ",") ?? ["en", "ja"]
        for f in frames { for size in sizes { for lang in langs {
            Loc.lang = lang
            let base = ["-SpiderDemo", "YES", "-SpiderStorefront", "JPN", "-SpiderFrameW", f[0], "-SpiderFrameH", f[1],
                        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + size]
            func shot(_ name: String) {
                let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                a.name = "w_\(f[0])_\(size)_\(lang)_\(name)"; a.lifetime = .keepAlways; add(a)
            }

            launch(extra: base + ["-SpiderShotOpen", "add"], defaults: ["scale": "month"]); sleep(3); shot("add"); app.terminate()

            launch(extra: base + ["-SpiderShotOpen", "stats", "-SpiderPlus", "YES"]); sleep(3)
            for i in 0..<4 {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
                sleep(1); if i >= 2 { shot("stats_\(i)") }
            }
            app.terminate()

            launch(extra: base + ["-SpiderShotOpen", "settings"]); sleep(3)
            if tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch) { sleep(2); shot("paywall") }
            app.terminate()

            launch(extra: base + ["-SpiderShotOpen", "tag"]); sleep(3)
            for _ in 0..<3 where !button("Delete Tag").isHittable { app.swipeUp() }
            if tapIfExists(button("Delete Tag")) { sleep(1); shot("tagdelete") }
            app.terminate()
        } } }
    }

    func testShootAllScreens() {
        defer { Loc.lang = "ja" }
        let env = ProcessInfo.processInfo.environment
        let langs = env["SPIDER_UITEST_LANGS"]?.components(separatedBy: ",") ?? ["en", "ko", "zh-Hans", "zh-Hant", "ja"]
        let sizes = env["SPIDER_UITEST_SIZES"]?.components(separatedBy: ",") ?? ["L", "XXL", "AccessibilityL"]

        let shots: [(String, String?, String, Int)] = [
            ("day", nil, "day", 2), ("month", nil, "month", 2), ("year", nil, "year", 2),
            ("add", "add", "month", 0), ("settings", "settings", "month", 4), ("stats", "stats", "month", 3),
            ("tag", "tag", "month", 1), ("edit", "edit", "month", 2), ("select", "select", "month", 0),
            ("paywall", "paywall", "month", 3),
        ]
        for size in sizes {
            for lang in langs {
                Loc.lang = lang
                for (name, open, scale, scrolls) in shots {
                    var extra = ["-SpiderDemo", "YES", "-SpiderStorefront", "JPN", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + size]
                    if let open { extra += ["-SpiderShotOpen", open == "paywall" ? "settings" : open] }

                    if open == "stats" { extra += ["-SpiderPlus", "YES"] }

                    let camp = ["ja": "キャンプ", "en": "Camping", "ko": "캠핑", "zh-Hans": "露营", "zh-Hant": "露營"][lang] ?? "Camping"
                    let seed: [[String: Any]]? = (open == "edit" || open == "select") ? [["title": camp, "day": 0, "minute": 0, "length": 3 * 1440, "allDay": true, "monthYear": true]] : nil
                    launch(extra: extra, seed: seed, defaults: ["scale": scale])
                    sleep(3)
                    if open == "paywall" {
                        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch
                        if !tapIfExists(row) { app.terminate(); continue }
                        sleep(2)
                    }
                    for i in 0...scrolls {

                        if i > 0 {
                            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42)))
                            sleep(1)
                        }
                        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                        a.name = "all_\(size)_\(lang)_\(name)_\(i)"; a.lifetime = .keepAlways; add(a)
                    }
                    app.terminate()
                }
            }
        }
    }

    func testShootYearGridRoll() {
        launch(extra: ["-SpiderDemo", "YES", "-SpiderPlus", "YES"], defaults: ["scale": "year", "display.yearGrid": true, "display.rollOn.year": true])
        XCTAssertTrue(button("Settings").waitForExistence(timeout: 15), "メイン画面が出ない")
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "yeargrid_roll_full_ja"; a.lifetime = .keepAlways; add(a)
        app.terminate()
    }

    func testCalendarRowWithoutPlus() {
        defer { Loc.lang = "ja" }
        for lang in ["ja", "en"] {
            Loc.lang = lang
            launch(extra: ["-SpiderPlus", "NO", "-SpiderShotOpen", "settings"])
            sleep(3)
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Calendar Integration"))).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(lang)：連携の行が無い")
            XCTAssertTrue(row.label.contains(L("Off")), "\(lang)：行に「オフ」が無い：\(row.label)")
            XCTAssertFalse(app.images["lock.fill"].exists || app.images["Lock"].exists, "\(lang)：鍵の印が残っている")
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "calrow_settings_\(lang)"; a.lifetime = .keepAlways; add(a)
            row.tap()
            let sw = app.switches[L("Calendar Import")].firstMatch
            XCTAssertTrue(sw.waitForExistence(timeout: 5), "\(lang)：連携の画面に入れない")
            let b = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            b.name = "calrow_inside_\(lang)"; b.lifetime = .keepAlways; add(b)
            sw.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "TimeSpinner Plus")).firstMatch.waitForExistence(timeout: 5), "\(lang)：スイッチで購入画面が出ない")
            let c = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            c.name = "calrow_paywall_\(lang)"; c.lifetime = .keepAlways; add(c)
            app.terminate()
        }
    }

    func testFallbackPriceOnlyInJapan() {
        for country in ["JPN", "USA"] {
            launch(extra: ["-SpiderNoProducts", "YES", "-SpiderStorefront", country])
            button("Settings").tap()
            XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("TimeSpinner Plus"))).firstMatch), "購入画面の入口が無い")
            sleep(3)
            let texts = app.staticTexts.allElementsBoundByIndex.map(\.label)
            let yen = texts.filter { $0.contains("¥") }
            if country == "JPN" {
                XCTAssertTrue(texts.contains("¥1,800"), "日本で控えの値段が出ない：\(texts)")
            } else {
                XCTAssertTrue(yen.isEmpty, "日本以外で円が出ている：\(yen)")
                XCTAssertGreaterThanOrEqual(app.activityIndicators.count, 3, "読み込み中の印が出ていない")
            }

            app.swipeUp(); app.swipeUp()
            sleep(1)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "paywall_\(country)"; a.lifetime = .keepAlways; add(a)
            app.terminate()
        }
    }

    func testPricesWhenStoreUnavailable() {
        launch()
        button("Settings").tap()
        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("TimeSpinner Plus"))).firstMatch))
        sleep(3)
        let prices = app.staticTexts.allElementsBoundByIndex.map(\.label).filter { $0.contains("¥") || $0.contains("$") || $0.contains("€") || $0.contains("₩") }
        print("PROBE prices=\(prices)")
        let cta = app.buttons.allElementsBoundByIndex.last { $0.label.lowercased().contains("start") || $0.label.contains("Continue") || $0.label.contains("Subscribe") || $0.label.contains("Try") }
        print("PROBE cta=\(cta?.label ?? "-")")
        cta?.tap()
        sleep(3)
        let alerts = app.alerts.count, sheets = app.sheets.count
        let notes = app.staticTexts.allElementsBoundByIndex.map(\.label).filter { $0.contains("try") || $0.contains("couldn") || $0.contains("Couldn") }
        print("PROBE afterTap alerts=\(alerts) sheets=\(sheets) notes=\(notes)")
    }
}

final class MidnightTests: SpiderUITestCase {

    func testAfterMidnightTodaysEarlyEventsWithRoll() {
        let cal = Calendar.current
        let nowMin = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        launch(seed: [["title": "あや", "minute": max(0, nowMin - 60), "length": 30, "monthYear": false],
                      ["title": "なわ", "fromNow": -10, "length": 60, "monthYear": false],
                      ["title": "あま", "day": 1, "minute": 30, "length": 30, "monthYear": false]],
               defaults: ["display.rollOn.day": true, "display.rollTo.day": 23])
        button("Daily").tap()
        sleep(2)
        let st = state()
        print("PROBE now=\(st["now"] ?? "") events=\(events().map { "\($0["title"] ?? "") \($0["start"] ?? "")" }) wheel=\(wheel().map { "\($0["title"] ?? "") \($0["start"] ?? "")" })")
        XCTAssertEqual(events().count, 3, "保存から消えている")
        XCTAssertTrue(wheel().contains { $0["title"] as? String == "あや" }, "今日の 0:00 過ぎに入れた予定が円に出ていない")
    }
}

final class TutorialShots: SpiderUITestCase {
    static let out = ProcessInfo.processInfo.environment["SPIDER_SHOT_DIR"] ?? NSTemporaryDirectory()

    func testShootAllSteps() {
        let app = XCUIApplication()
        app.launchArguments += ["-SpiderUITest", "YES"] + (ProcessInfo.processInfo.environment["SPIDER_SHOT_ARGS"].map { $0.split(separator: " ").map(String.init) } ?? [])

        if let defaults = ProcessInfo.processInfo.environment["SPIDER_UITEST_DEFAULTS"] { app.launchEnvironment["SPIDER_UITEST_DEFAULTS"] = defaults }
        app.launch()
        self.app = app
        let next = app.buttons.matching(NSPredicate(format: "label IN %@", ["次へ", "Next", "다음", "下一步"])).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 10), "チュートリアルが出ない")
        for i in 1...10 {
            sleep(1)
            let shot = XCUIScreen.main.screenshot()
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: "\(Self.out)/tutorial_\(i).png"))

            let a = XCTAttachment(screenshot: shot)
            a.name = "tutorial_\(i)"; a.lifetime = .keepAlways; add(a)
            guard next.exists else { break }
            next.tap()
        }
    }
}

final class RollSettingsTests: SpiderUITestCase {

    func testPerScaleMenus() {
        launch()
        button("Settings").tap()
        app.swipeUp()
        XCTAssertTrue(tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Show Next in Passed Time"))).firstMatch))
        XCTAssertFalse(app.switches[L("Show Next in Passed Time")].exists, "全体のスイッチが残っている")

        for row in ["Year View", "Month View", "Day View"] {
            let menu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L(row + ","))).firstMatch
            if !menu.waitForExistence(timeout: 3) { printScreen("\(row) のメニュー") }
            XCTAssertTrue(menu.exists, "\(row) のメニューが無い")
            XCTAssertTrue(menu.label.hasSuffix(L("Off")), "\(row) の初めの値がオフでない：\(menu.label)")
        }

        let hour = min(23, Calendar.current.component(.hour, from: Date()) + 2)

        let h12 = hour % 12 == 0 ? 12 : hour % 12

        let label = Loc.lang == "ja" ? "\(hour):00まで" : "Until \(h12):00"
        let suffix = Loc.lang == "ja" ? "まで" : (hour < 12 ? "AM" : "PM")
        let daily = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Daily,"))).firstMatch
        XCTAssertTrue(tapIfExists(daily))
        let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@", label, suffix)).firstMatch

        for _ in 0..<3 where !item.waitForExistence(timeout: 1) {

            let mid = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", suffix)).allElementsBoundByIndex.dropFirst(4).first
            guard let mid else { break }
            mid.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.3, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)), withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        if !item.exists { print("PROBE menu2=\(app.buttons.allElementsBoundByIndex.map(\.label).filter { $0.hasSuffix(suffix) })") }
        if !item.waitForExistence(timeout: 3) { print("PROBE menu=\(app.buttons.allElementsBoundByIndex.map(\.label).filter { $0.contains(L("Off")) || $0.contains(":") })") }
        XCTAssertTrue(tapIfExists(item), "Daily に \(label) が無い")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Show Next in Passed Time"))).firstMatch
        for dir in 0..<4 where !(row.exists && row.isHittable) { dir < 2 ? app.swipeDown() : app.swipeUp() }
        XCTAssertTrue(tapIfExists(row), "設定に戻ると行が無い")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Daily") + Loc.sep + label)).firstMatch.waitForExistence(timeout: 3), "選んだ範囲が出ていない")
    }
}

final class CustomRepeatTests: SpiderUITestCase {

    func testEveryThreeDays() {
        launch()
        openNewEvent()
        typeTitle("さら")
        pick("Repeat", "Custom")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Custom"))).firstMatch
        for _ in 0..<3 where !(row.exists && row.isHittable) { app.swipeUp() }
        XCTAssertTrue(tapIfExists(row), "カスタムの欄が無い")
        XCTAssertTrue(app.navigationBars[L("Custom")].waitForExistence(timeout: 3), "カスタムの画面が開かない")
        pick("Frequency", "Every Day")
        let stepper = app.steppers.firstMatch
        XCTAssertTrue(stepper.waitForExistence(timeout: 3))
        stepper.buttons.element(boundBy: 1).tap()
        stepper.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.staticTexts[L("Every 3 days")].exists || app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", L("3"))).count > 0)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        save()
        eventually("一覧に3日おき") {
            let starts = list().filter { $0["title"] as? String == "さら" }.compactMap { $0["start"] as? String }
            guard starts.count >= 3 else { return false }
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm"
            let d = starts.compactMap { f.date(from: $0) }
            return zip(d, d.dropFirst()).allSatisfy { Int($1.timeIntervalSince($0) / 86_400 + 0.5) == 3 }
        }
        XCTAssertEqual(events().first?["repeat"] as? String, "custom")
        openFromList("さら")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Repeat, Custom"))).firstMatch.waitForExistence(timeout: 3), "開き直すとカスタムでなくなっている")
    }

    func testWeekdayLabelShots() {
        for lang in ["ja", "en"] {
            Loc.lang = lang
            launch()
            openNewEvent()
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "曜日・\(lang)"; a.lifetime = .keepAlways; add(a)
            button("Cancel").tap()
            app.terminate()
        }
        Loc.lang = "ja"
    }

    func testWeekdaysOpensAsWeekdays() {
        launch(seed: [["title": "かわ", "fromNow": 60, "length": 60, "repeat": "weekdays", "monthYear": true]])
        openFromList("かわ")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L("Repeat, Every Weekday"))).firstMatch.waitForExistence(timeout: 3), "平日が平日のまま開かない")
    }
}

final class WidgetTimingTests: XCTestCase {
    private func env(_ key: String, _ fallback: Double) -> Double {
        Double(ProcessInfo.processInfo.environment[key] ?? "") ?? fallback
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func testTapWheel() throws {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.press(.home)
        sleep(1)

        let named = NSPredicate(format: "label CONTAINS 'TimeSpinner' OR identifier CONTAINS 'SpiderWheel'")
        var widget: XCUIElement?
        for _ in 0..<14 {
            for cand in sb.descendants(matching: .any).matching(named).allElementsBoundByIndex where cand.exists {
                if cand.frame.width > 250 && cand.isHittable { widget = cand; break }

                let inner = cand.descendants(matching: .other).element(boundBy: 0)
                if inner.exists && inner.frame.width > 250 && inner.frame.height > 250 { widget = inner; break }
            }
            if widget != nil { break }
            sb.swipeLeft()
            sleep(1)
        }
        guard let widget else {
            print("WIDGETTIMING 見つからない\n\(sb.debugDescription)")
            XCTFail("ウィジェットが見つからない")
            return
        }

        let screenW = sb.windows.element(boundBy: 0).frame.width
        for _ in 0..<14 {
            let x = widget.frame.minX
            if x >= -10 && x < screenW - 10 { break }
            if x >= screenW - 10 { sb.swipeLeft() } else { sb.swipeRight() }
            sleep(1)
        }
        guard widget.frame.minX >= -10 && widget.frame.maxX <= screenW + 10 else {
            XCTFail("ウィジェットが画面の中に来ない：\(widget.frame) 画面の幅 \(screenW)")
            return
        }
        print("WIDGETTIMING frame \(widget.frame)")
        shot("押す前")
        let taps = Int(env("SPIDER_WIDGET_TAPS", 15)), gap = env("SPIDER_WIDGET_GAP", 12)
        for i in stride(from: 1, through: taps, by: 1) {
            print("WIDGETTIMING tap \(i) \(Date().timeIntervalSince1970)")
            widget.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: gap)
            shot("押した\(i)回目")
        }
        let tail = env("SPIDER_WIDGET_TAIL", 0)
        var waited = 0.0
        while waited < tail {
            Thread.sleep(forTimeInterval: 30); waited += 30
            shot("押し終わって\(Int(waited))秒")
        }
    }
}

final class SpiderParity: XCTestCase {
    func testParityDump() throws {
        let env = ProcessInfo.processInfo.environment
        guard let planPath = env["PARITY_PLAN"], let out = env["PARITY_OUT"] else { throw XCTSkip("PARITY_PLAN が無い") }
        let data = try Data(contentsOf: URL(fileURLWithPath: planPath))
        let plan = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []
        try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        for state in plan {
            guard let name = state["name"] as? String else { continue }
            let app = XCUIApplication()

            app.launchArguments = ["-SpiderUITest", "YES"] + (state["args"] as? [String] ?? [])
            app.launch()
            _ = app.wait(for: .runningForeground, timeout: 20)

            if let w = state["wait"] as? Double { Thread.sleep(forTimeInterval: w) }

            for label in state["taps"] as? [String] ?? [] {
                _ = settle(app)
                let el = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
                var n = 0
                while (!el.exists || !el.isHittable) && n < 6 { app.swipeUp(velocity: .slow); n += 1 }
                if el.exists && el.isHittable { el.tap() } else { print("PARITY_MISS \(name) \(label)") }
            }
            let scrolls = state["scrolls"] as? Int ?? 0
            for page in 0...scrolls {

                if page > 0 {
                    let list = app.collectionViews.firstMatch.exists ? app.collectionViews.firstMatch : app.scrollViews.firstMatch
                    if list.exists { list.swipeUp(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
                }
                let nodes = settle(app)
                let file = "\(out)/\(name)\(page > 0 ? "~\(page)" : "").json"
                let window = app.frame
                let obj: [String: Any] = ["name": name, "page": page, "width": window.width, "height": window.height, "nodes": nodes]
                try JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]).write(to: URL(fileURLWithPath: file))
                print("PARITY_DUMP \(file) \(nodes.count)")

                if env["PARITY_SHOTS"] != nil {
                    try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: String(file.dropLast(5)) + ".png"))
                }
            }

        }
    }

    private func settle(_ app: XCUIApplication) -> [[String: Any]] {
        var last = ""
        var nodes: [[String: Any]] = []
        let end = Date().addingTimeInterval(20)
        while Date() < end {
            guard let snap = try? app.snapshot() else { Thread.sleep(forTimeInterval: 0.4); continue }
            nodes = []
            collect(snap, into: &nodes)
            let sign = nodes.map { "\($0["label"] ?? "")\($0["x"] ?? 0)\($0["y"] ?? 0)\($0["w"] ?? 0)\($0["h"] ?? 0)" }.joined(separator: "|")
            if sign == last && !nodes.isEmpty { return nodes }
            last = sign
            Thread.sleep(forTimeInterval: 0.5)
        }
        return nodes
    }

    private func collect(_ s: XCUIElementSnapshot, into out: inout [[String: Any]]) {
        let label = s.label, id = s.identifier
        let value = (s.value as? String) ?? ""
        if !label.isEmpty || !id.isEmpty || !value.isEmpty, id != "uitest.state" {
            let f = s.frame
            out.append(["type": Self.typeName(s.elementType), "label": label, "id": id, "value": value,
                        "x": round(f.minX * 10) / 10, "y": round(f.minY * 10) / 10, "w": round(f.width * 10) / 10, "h": round(f.height * 10) / 10,
                        "enabled": s.isEnabled, "selected": s.isSelected])
        }
        for c in s.children { collect(c, into: &out) }
    }

    private static func typeName(_ t: XCUIElement.ElementType) -> String {
        switch t {
        case .button: "button"
        case .staticText: "text"
        case .image: "image"
        case .switch, .toggle: "switch"
        case .textField, .secureTextField, .textView: "field"
        case .cell: "cell"
        case .slider: "slider"
        case .picker, .pickerWheel, .datePicker: "picker"
        case .segmentedControl: "segmented"
        case .link: "link"
        case .menuItem, .menuButton: "menu"
        case .scrollView, .collectionView, .table: "scroll"
        default: "other"
        }
    }
}

final class WidgetHomeShots: XCTestCase {
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    private func keep(_ name: String, tree: Bool = false) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
        if tree { let d = XCTAttachment(string: sb.debugDescription); d.name = name + "_tree"; d.lifetime = .keepAlways; add(d) }
    }
    private func first(_ labels: [String], type: XCUIElement.ElementType = .any) -> XCUIElement {
        sb.descendants(matching: type).matching(NSPredicate(format: "label IN %@", labels)).firstMatch
    }
    private func need(_ e: XCUIElement, _ name: String, _ t: TimeInterval = 90) throws {
        if !e.waitForExistence(timeout: t) { keep("missing_" + name, tree: true); throw XCTSkip("見つからない：" + name) }
    }

    private func openGallery() throws {
        let edit = first(["編集", "Edit"], type: .button)
        if !edit.exists {
            sb.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.92)).press(forDuration: 2.5)
        }
        try need(edit, "edit")
        edit.tap()
        let menu = first(["ウィジェットを追加", "Add Widget"])
        try need(menu, "addMenu", 60)
        menu.tap()
        let search = sb.searchFields.firstMatch
        try need(search, "search")
        search.tap()
        search.typeText("TimeSpinner")
        let named = NSPredicate(format: "label CONTAINS 'TimeSpinner'")
        let deadline = Date().addingTimeInterval(60)
        var hit: XCUIElement?
        while hit == nil && Date() < deadline {
            hit = sb.descendants(matching: .any).matching(named).allElementsBoundByIndex.first {
                $0.elementType != .searchField && $0.isHittable && $0.frame.minY > search.frame.maxY
            }
            if hit == nil { usleep(500_000) }
        }
        guard let hit else { keep("missing_result", tree: true); throw XCTSkip("見つからない：検索の結果") }
        hit.tap()
    }

    private var detailAdd: XCUIElement {
        sb.buttons.matching(NSPredicate(format: "label CONTAINS 'ウィジェットを追加' AND label != 'ウィジェットを追加'")).firstMatch
    }

    private var preview: XCUIElement {
        sb.buttons.matching(NSPredicate(format: "label BEGINSWITH 'TimeSpinner' AND value CONTAINS 'ウィジェット'")).firstMatch
    }

    func testAddSmallAndMedium() throws {
        for (i, size) in ["小", "中"].enumerated() {
            if !detailAdd.exists {
                if i == 0 { XCUIDevice.shared.press(.home) }
                try openGallery()
            }
            try need(detailAdd, "detailAdd_\(size)")
            try need(preview, "preview_\(size)")

            var tries = 0
            while !((preview.value as? String ?? "").contains(size)) && tries < 4 {
                let before = preview.value as? String ?? ""
                preview.swipeLeft()
                let until = Date().addingTimeInterval(45)
                while (preview.value as? String ?? "") == before && Date() < until { usleep(500_000) }
                tries += 1
            }
            keep("detail_\(size)", tree: !((preview.value as? String ?? "").contains(size)))
            guard (preview.value as? String ?? "").contains(size) else { throw XCTSkip("見本が「\(size)」にならない") }
            detailAdd.tap()
            _ = detailAdd.waitForNonExistence(timeout: 60)
        }
        let done = first(["完了", "Done"], type: .button)
        try need(done, "done")
        done.tap()
        _ = done.waitForNonExistence(timeout: 60)
        keep("home_after", tree: true)
    }

    func testGalleryAllSizes() throws {
        XCUIDevice.shared.press(.home)
        if !detailAdd.exists { try openGallery() }
        try need(detailAdd, "detailAdd")
        try need(preview, "preview")
        var seen: [String] = []
        for _ in 0..<5 {
            let v = preview.value as? String ?? ""
            if seen.contains(v) { break }
            seen.append(v)
            keep("gallery_\(seen.count)_\(v.replacingOccurrences(of: ", ", with: "_"))")
            preview.swipeLeft()
            let until = Date().addingTimeInterval(45)
            while (preview.value as? String ?? "") == v && Date() < until { usleep(500_000) }
        }
        let close = sb.buttons.matching(NSPredicate(format: "label == '閉じる'")).firstMatch
        if close.exists { close.tap() }
        let done = first(["完了", "Done"], type: .button)
        if done.waitForExistence(timeout: 30) { done.tap() }
    }
}

extension XCUIElement {

    var switchOn: Bool { (value as? String) == "1" }

    func tapKnob() { coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap() }
}

final class TopBarHeightTests: SpiderUITestCase {
    func testTabsStayStill() {
        launch()
        var tops: [String] = []
        for name in ["Year View", "Month View", "Week View", "Day View"] {

            let tab = name == "Week View" ? app.buttons["\u{9031}\u{9593}"].firstMatch : button(name)
            tab.tap()
            sleep(2)
            let nowTop = tab.frame.minY
            keep("current_\(name)")
            let w = app.windows.firstMatch
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
                .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.20)))
            sleep(2)
            let movedTop = tab.frame.minY
            let today = button("Today")
            let moved = today.exists
            keep("moved_\(name)")
            tops.append("\(name) current=\(nowTop) moved=\(movedTop) didMove=\(moved)")
            if moved { today.tap(); sleep(2) }
        }
        for t in tops { print("TOPBAR \(t)") }
    }

    private func keep(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }
}

final class WatchDesignShots: SpiderUITestCase {
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }
    private func start(plus: Bool = true, frame: String = "none", dial: String = "black", look: String = "dark") {
        launch(extra: ["-SpiderDemo", "YES", "-SpiderDemoReset", "YES", "-SpiderPlus", plus ? "YES" : "NO"],
               defaults: ["app.watchFrame": frame, "app.watchDial": dial, "ui.appearance": look])
        XCTAssertTrue(button("Settings").waitForExistence(timeout: 20))
        sleep(2)
    }
    private func openDesign() {
        button("Settings").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", L("Watch Design"))).firstMatch
        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 10))
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        shot("settings-row")
        row.tap()
        XCTAssertTrue(app.buttons[L("Gold")].firstMatch.waitForExistence(timeout: 10), "選ぶ画面が開かない")
        sleep(1)
    }
    private func tab(_ name: String) {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", L(name))).firstMatch.tap(); sleep(1)
    }

    private func choose(_ name: String) {
        let b = app.buttons[L(name)].firstMatch, w = app.windows.firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 10), "\(name) が無い")
        for _ in 0..<8 where b.frame.minX < 8 || b.frame.maxX > w.frame.width - 8 {
            let y = b.frame.midY / w.frame.height, right = b.frame.midX > w.frame.width / 2
            w.coordinate(withNormalizedOffset: CGVector(dx: right ? 0.7 : 0.4, dy: y))
                .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: right ? 0.4 : 0.7, dy: y)))
            sleep(1)
        }
        b.tap(); sleep(1)
    }

    func testPicker() {
        start()
        shot("home-off")
        openDesign(); shot("picker-off")
        choose("Gold"); shot("picker-gold")
        tab("Dial"); shot("picker-dial")
        choose("Green"); shot("picker-gold-green")
        let sw = app.switches[L("Watch Design")].firstMatch
        XCTAssertEqual(sw.value as? String, "1")
        sw.tap(); sleep(1); shot("picker-switch-off")
        choose("White"); shot("picker-dial-turns-on")
        XCTAssertEqual(sw.value as? String, "1", "文字盤を選んでもオンにならない")
    }

    func testPickerKeepsPlace() {
        start(frame: "birch", dial: "leather", look: "light")
        app.terminate(); app.launch(); XCTAssertTrue(button("Settings").waitForExistence(timeout: 20)); sleep(2)
        openDesign(); shot("light-frame-end")
        tab("Dial"); shot("light-dial-end")
    }

    func testNoPlus() {
        start(plus: false, frame: "gold", dial: "white")
        shot("noplus-home")
        openDesign(); shot("noplus-picker")
        app.buttons[L("Gold")].firstMatch.tap(); sleep(3); shot("noplus-paywall")
    }

    func testTurn() {
        start(frame: "silver", dial: "black")
        shot("turn-0")
        let w = app.windows.firstMatch
        func drag(_ a: CGVector, _ b: CGVector, _ v: XCUIGestureVelocity) {
            w.coordinate(withNormalizedOffset: a).press(forDuration: 0.03, thenDragTo: w.coordinate(withNormalizedOffset: b), withVelocity: v, thenHoldForDuration: 0)
            sleep(2)
        }
        let l = CGVector(dx: 0.12, dy: 0.45), r = CGVector(dx: 0.9, dy: 0.45), u = CGVector(dx: 0.35, dy: 0.28), d = CGVector(dx: 0.35, dy: 0.55)
        drag(r, l, .slow); shot("turn-left")
        drag(l, r, .slow); shot("turn-right")
        drag(d, u, .slow); shot("turn-up")
        drag(u, d, .slow); shot("turn-down")
        drag(r, CGVector(dx: 0.78, dy: 0.45), .slow); shot("turn-back")
        drag(r, l, .fast); shot("turn-fast")
    }
}

final class ReviewShots: XCTestCase {
    func testReview() {
        continueAfterFailure = false
        let app = XCUIApplication(), home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.launchArguments = ["-tutorial.completed", "YES", "-SpiderPlus", "YES", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        for n in 1...3 {
            app.launch()
            if n == 1 {
                let a = home.alerts.firstMatch
                XCTAssertTrue(a.waitForExistence(timeout: 60)); a.buttons.element(boundBy: 0).tap()
            }
            sleep(10)
            let p = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            p.name = "review\(n)"; p.lifetime = .keepAlways; add(p)
            app.terminate()
        }
    }
}
