import SwiftUI
import UIKit
import Charts
import UniformTypeIdentifiers
import UserNotifications

func categoryTint(_ name: String) -> Color {
    switch name { case "blue": return .blue; case "purple": return .purple; case "orange": return .orange; case "pink": return .pink; case "red": return .red; default: return .green }
}
struct NativeActionStyle: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.0, *) { content.buttonStyle(.glassProminent) }
        else { content.buttonStyle(.borderedProminent) }
    }
}
struct CustomCategoriesView: View {
    @EnvironmentObject var store: Store
    @State private var name = ""
    @State private var symbol = "tag"
    @State private var color = "green"
    @State private var editing: UUID?
    let symbols = ["tag","cup.and.saucer","book","gamecontroller","gift","airplane","house","pawprint","heart","cart","music.note","graduationcap"]
    var body: some View {
        Form {
            Section(store.l("Custom categories","Özel kategoriler")) {
                if (store.ledger.options.customCategories ?? []).isEmpty { Text(store.t("empty")).font(.subheadline).foregroundStyle(.secondary) }
                ForEach(store.ledger.options.customCategories ?? []) { c in
                    Button { editing = c.id; name = c.name; symbol = c.symbol; color = c.color } label: { MenuTile(title:c.name,symbol:c.symbol,color:categoryTint(c.color)) }
                }
            }
            Section(store.l("Edit category","Kategori düzenle")) {
                TextField(store.l("Name","Ad"),text:$name)
                Picker(store.l("Icon","Simge"),selection:$symbol) { ForEach(symbols,id:\.self) { Image(systemName:$0).tag($0) } }
                ColorPalettePicker(title:store.l("Color","Renk"),keys:["green","blue","purple","orange","pink","red"],selection:$color,isTheme:false)
                Button {
                    let n = String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(80))
                    guard !n.isEmpty else { return }
                    var cat = CustomCategory(name:n,symbol:symbol,color:color); if let editing { cat.id = editing }
                    store.changeExtras { ex in var all = ex.customCategories ?? []; all.removeAll {$0.id == cat.id}; all.append(cat); ex.customCategories = all }
                    editing = nil; name = ""
                } label: { MenuTile(title:store.t("save"),symbol:"checkmark",color:store.accent) }.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                if let editing {
                    Button(store.t("cancel")) { self.editing = nil; name = "" }
                    Button(store.t("delete"),role:.destructive) {
                        var next = store.ledger
                        var ex = next.options; ex.customCategories?.removeAll {$0.id == editing}; next.extras = ex
                        for i in next.entries.indices where next.entries[i].customCategoryID == editing { next.entries[i].customCategoryID = nil }
                        if store.save(next) { self.editing = nil; name = "" }
                    }
                }
            }
        }.navigationTitle(store.l("Custom categories","Özel kategoriler"))
    }
}
struct CustomCategoryReport: View {
    @EnvironmentObject var store: Store
    let entries: [Entry]
    var body: some View {
        if let cats = store.ledger.options.customCategories, !cats.isEmpty {
            VStack(alignment:.leading,spacing:12) {
                Text(store.l("Custom categories","Özel kategoriler")).font(.headline)
                ForEach(cats) { c in
                    let amount = entries.filter {$0.kind == .expense && $0.customCategoryID == c.id}.reduce(Decimal.zero) {$0+$1.amount}
                    LabeledContent { Text(store.money(amount)) } label: { Label(c.name,systemImage:c.symbol).foregroundStyle(categoryTint(c.color)) }
                }
            }.padding(18).background(.background,in:RoundedRectangle(cornerRadius:20))
        }
    }
}
struct SubscriptionCenter: View {
    @EnvironmentObject var store: Store
    @State private var draft: PlanDraft?
    var plans: [PaymentPlan] { store.ledger.options.plans.filter {$0.subscription == true && $0.kind == .expense && $0.remaining != 0} }
    var body: some View {
        List {
            Section {
                DetailHero(title:store.l("Annual cost","Yıllık maliyet"),value:store.money(plans.reduce(0) {$0+store.ledger.subscriptionAnnual($1)}),symbol:"repeat",color:.purple,subtitle:store.l("Monthly equivalent","Aylık karşılığı") + " · " + store.money(plans.reduce(0) {$0+store.ledger.subscriptionAnnual($1)}/12)).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section { NavigationLink { SubscriptionSimulator() } label: { MenuTile(title:store.l("Subscription simulator","Abonelik simülatörü"),symbol:"chart.line.uptrend.xyaxis",color:.purple) } }
            if plans.isEmpty { DetailEmpty(symbol:"repeat",title:store.t("empty"),color:.purple) }
            ForEach(plans) { p in
                Button { draft = PlanDraft(kind:.recurring,subscription:true,plan:p) } label: {
                    DetailRow(title:p.name,value:store.money(p.amount),symbol:p.category.symbol,color:.purple,subtitle:store.date(p.next) + " · " + store.money(store.ledger.subscriptionAnnual(p)) + " / " + store.l("Year","Yıl"))
                }.buttonStyle(.plain)
            }
        }.navigationTitle(store.l("Subscriptions","Abonelikler")).toolbar { ToolbarItem(placement:.topBarTrailing) { Button { draft = PlanDraft(kind:.recurring,subscription:true) } label: { Image(systemName:"plus") } } }.sheet(item:$draft) { PlanEditor(draft:$0) }
    }
}
struct UpcomingPayments: View {
    @EnvironmentObject var store: Store
    @State private var days = 30
    var body: some View {
        let horizon = Calendar.current.date(byAdding:.day,value:days,to:Date()) ?? Date()
        let upcoming = store.ledger.options.plans.filter {$0.remaining != 0 && $0.next <= horizon}.sorted {$0.next < $1.next}
        let s = Summary(ledger:store.ledger)
        let projected: Ledger = { var l = store.ledger; l.postDue(through:horizon); return l }()
        let pending = projected.entries.filter {$0.date > Date() && $0.date <= horizon}
        let expenses = pending.filter {$0.kind == .expense}.reduce(Decimal.zero) {$0+$1.amount}
        let incomes = pending.filter {$0.kind == .income}.reduce(Decimal.zero) {$0+$1.amount}
        List {
            Section { DetailHero(title:store.l("Scheduled expenses","Planlanan harcamalar"),value:store.money(expenses),symbol:"calendar.badge.clock",color:.orange).listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
            Picker(store.l("Days","Gün"),selection:$days) { Text("7").tag(7); Text("30").tag(30); Text("90").tag(90) }.pickerStyle(.segmented)
            Section { DetailRow(title:store.l("Scheduled income","Planlanan gelir"),value:store.money(incomes),symbol:"arrow.down.left",color:.green); DetailRow(title:store.l("Current balance after scheduled payments","Planlı ödemeler sonrası mevcut bakiye"),value:store.money(s.available+incomes-expenses),symbol:"wallet.bifold",color:.teal); Text(store.l("Excludes new monthly budgets and unplanned transactions.","Yeni aylık bütçeler ve plansız işlemler dahil değildir.")).font(.caption).foregroundStyle(.secondary) }
            Section(store.l("Next payments","Sonraki ödemeler")) { if upcoming.isEmpty { DetailEmpty(symbol:"calendar",title:store.t("empty"),color:.orange) }; ForEach(upcoming) { p in DetailRow(title:p.name,value:store.money(p.amount),symbol:p.category.symbol,color:p.kind == .income ? .green : .orange,subtitle:store.date(p.next)) } }
        }.navigationTitle(store.l("Upcoming payments","Yaklaşan ödemeler"))
    }
}
struct NoSpendCard: View {
    @EnvironmentObject var store: Store
    @AppStorage("noSpendGoal") private var goal = 7
    var body: some View {
        let s = Summary(ledger:store.ledger)
        let days = store.ledger.noSpendDays(from:s.cycle.start,through:Date())
        VStack(alignment:.leading,spacing:8) {
            Label(store.l("No-spend goal","Harcamama hedefi"),systemImage:"leaf").font(.headline)
            LabeledContent(store.l("Days without expenses","Harcamasız günler"),value:"\(days) / \(goal)")
            MotionProgress(value:min(1,Double(days)/Double(max(1,goal))),tint:store.accent).accessibilityLabel(store.l("No-spend days","Harcamasız günler"))
            Stepper(store.l("Goal days","Hedef gün") + ": \(goal)",value:$goal,in:1...31).font(.caption)
        }.padding(16).background(.background,in:RoundedRectangle(cornerRadius:20))
    }
}
struct FavoritesView: View {
    @EnvironmentObject var store: Store
    var select: ((Entry)->Void)?
    var body: some View {
        List {
            ForEach(store.ledger.options.favorites ?? []) { f in
                if let select { Button { select(f.entry) } label: { EntryRow(entry:f.entry,hidden:false) }.buttonStyle(.plain) }
                else { EntryRow(entry:f.entry,hidden:false) }
            }.onDelete { index in store.changeExtras { ex in var fav = ex.favorites ?? []; fav.remove(atOffsets:index); ex.favorites = fav } }
            if (store.ledger.options.favorites ?? []).isEmpty { Text(store.l("Save a transaction as a favorite from its editor.","İşlem düzenleyicisinden favorilere ekleyebilirsin.")).foregroundStyle(.secondary) }
        }.navigationTitle(store.l("Favorites","Favoriler"))
    }
}
struct BulkEntries: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let entries: [Entry]
    @State private var selected = Set<UUID>()
    @State private var category: Category = .other
    @State private var noteTag = ""
    @State private var confirm = false
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(store.l("Select all","Tümünü seç")) { selected = Set(entries.map(\.id)) }
                    Picker(store.t("categories"),selection:$category) { ForEach(Category.allCases) { Text(store.t($0.rawValue)).tag($0) } }
                    Button(store.l("Apply category","Kategoriyi uygula")) { update() }.disabled(selected.isEmpty)
                    TextField(store.l("Add tag","Etiket ekle"),text:$noteTag)
                    Button(store.l("Apply tag","Etiketi uygula")) { update(tagOnly:true) }.disabled(selected.isEmpty || noteTag.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    Button(store.l("Delete selected","Seçilenleri sil"),role:.destructive) { confirm = true }.disabled(selected.isEmpty)
                }
                ForEach(entries) { e in Button { if selected.contains(e.id) { selected.remove(e.id) } else { selected.insert(e.id) } } label: {
                    HStack { Image(systemName:selected.contains(e.id) ? "checkmark.circle.fill" : "circle"); EntryRow(entry:e,hidden:false) }
                }.buttonStyle(.plain) }
            }.navigationTitle(store.l("Bulk edit","Toplu düzenleme")).toolbar { ToolbarItem(placement:.cancellationAction) { Button(store.t("close")) { dismiss() } } }
            .confirmationDialog(store.l("Delete selected","Seçilenleri sil"),isPresented:$confirm,titleVisibility:.visible) { Button(store.t("delete"),role:.destructive) { store.bulkRemove(selected); dismiss() } }
        }
    }
    func update(tagOnly: Bool = false) {
        var next = store.ledger
        for i in next.entries.indices where selected.contains(next.entries[i].id) {
            if tagOnly { var tags = next.entries[i].tags ?? []; let tag = String(noteTag.trimmingCharacters(in:.whitespacesAndNewlines).prefix(50)); if !tags.contains(tag) && tags.count < 20 { tags.append(tag) }; next.entries[i].tags = tags }
            else if next.entries[i].kind == .expense { next.entries[i].category = category; next.entries[i].customCategoryID = nil }
        }
        if store.save(next) { dismiss() }
    }
}
struct TrashView: View {
    @EnvironmentObject var store: Store
    @State private var clear = false
    var items: [TrashedEntry] { (store.ledger.options.trash ?? []).filter {Date().timeIntervalSince($0.removed)<30*86400}.sorted {$0.removed>$1.removed} }
    var body: some View {
        List {
            Section { Text(store.l("Deleted entries can be restored for 30 days.","Silinen işlemler 30 gün boyunca geri yüklenebilir.")).font(.caption) }
            ForEach(items) { item in
                VStack(alignment:.leading,spacing:8) { EntryRow(entry:item.entry,hidden:false); Button { store.restoreTrash(item.id) } label: { MenuTile(title:store.l("Restore","Geri yükle"),symbol:"arrow.uturn.backward",color:.green) }.buttonStyle(.borderless) }
            }
            if items.isEmpty { DetailEmpty(symbol:"trash",title:store.t("empty"),color:.gray) } else { Button(role:.destructive) { clear = true } label: { MenuTile(title:store.l("Empty trash","Çöp kutusunu boşalt"),symbol:"trash",color:.red,destructive:true) } }
        }.navigationTitle(store.l("Recently deleted","Son silinenler")).confirmationDialog(store.l("Empty trash","Çöp kutusunu boşalt"),isPresented:$clear,titleVisibility:.visible) { Button(store.t("delete"),role:.destructive) { store.changeExtras {$0.trash = []} } }.onAppear {store.purgeTrash()}
    }
}
enum ReceiptPreview {
    static func compress(_ image: UIImage) -> Data? {
        let ratio = min(1,1600/max(1,max(image.size.width,image.size.height)))
        let size = CGSize(width:max(1,image.size.width*ratio),height:max(1,image.size.height*ratio))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let rendered = UIGraphicsImageRenderer(size:size,format:format).image {_ in image.draw(in:CGRect(origin:.zero,size:size))}
        for quality in [0.8,0.55,0.3] { if let data = rendered.jpegData(compressionQuality:quality), data.count <= 2_000_000 { return data } }
        return nil
    }
    static func write(_ file: ReceiptFile) throws -> URL {
        let ext = URL(fileURLWithPath:file.name).pathExtension.lowercased()
        let safe = ["pdf","jpg","jpeg","png","heic","heif","gif","tiff"].contains(ext) ? ext : "dat"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(safe)
        try file.data.write(to:url,options:[.atomic,.completeFileProtection]); return url
    }
}
enum LocalSnapshots {
    static var folder: URL? {
        guard let base = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first else { return nil }
        var dir = base.appendingPathComponent("LogletSnapshots",isDirectory:true)
        do { try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.protectionKey:FileProtectionType.complete]); var values = URLResourceValues(); values.isExcludedFromBackup = true; try? dir.setResourceValues(values); return dir } catch { return nil }
    }
    static var files: [URL] { guard let dir = folder else { return [] }; return ((try? FileManager.default.contentsOfDirectory(at:dir,includingPropertiesForKeys:nil)) ?? []).filter {$0.pathExtension == "json"}.sorted {$0.lastPathComponent > $1.lastPathComponent} }
    static func clear() { for url in files { try? FileManager.default.removeItem(at:url) } }
    static func preserveBeforeRestore(_ data: Data) throws {
        guard let folder else { throw CocoaError(.fileWriteUnknown) }
        let f = DateFormatter(); f.locale = Locale(identifier:"en_US_POSIX"); f.dateFormat = "yyyy-MM-dd-HHmmss"
        let url = folder.appendingPathComponent(f.string(from:Date())+"-restore-"+UUID().uuidString).appendingPathExtension("json")
        try data.write(to:url,options:[.atomic,.completeFileProtection])
    }
    static func writeDaily(_ ledger: Ledger) {
        guard let folder else { return }
        let f = DateFormatter(); f.locale = Locale(identifier:"en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        let url = folder.appendingPathComponent(f.string(from:Date())).appendingPathExtension("json")
        do { try Transfer.json(ledger).write(to:url,options:[.atomic,.completeFileProtection]); for old in files.dropFirst(14) { try? FileManager.default.removeItem(at:old) } } catch { }
    }
}
struct SnapshotsView: View {
    @EnvironmentObject var store: Store
    @State private var files = LocalSnapshots.files
    @State private var pending: URL?
    @State private var confirm = false
    var body: some View {
        List {
            Text(store.l("Up to 14 daily local snapshots. Export JSON separately before reinstalling.","En fazla 14 günlük yerel yedek. Yeniden yüklemeden önce JSON dışa aktar.")).font(.caption).foregroundStyle(.secondary)
            Button { LocalSnapshots.writeDaily(store.ledger); files = LocalSnapshots.files } label: { MenuTile(title:store.l("Create backup now","Şimdi yedekle"),symbol:"externaldrive.badge.plus",color:.blue) }
            ForEach(files,id:\.self) { url in
                HStack { Button { pending = url; confirm = true } label: {MenuTile(title:url.deletingPathExtension().lastPathComponent,symbol:"doc.text",color:.blue)}.buttonStyle(.borderless); ShareLink(item:url).buttonStyle(.borderless) }
            }
        }.navigationTitle(store.l("Local backups","Yerel yedekler")).confirmationDialog(store.t("restore"),isPresented:$confirm,titleVisibility:.visible) { Button(store.t("restore"),role:.destructive) {
            guard let pending else {return}; do { let l = try Transfer.decodeJSON(Data(contentsOf:pending)); if store.restore(l) { files = LocalSnapshots.files } } catch {store.error = true}
        } } message: { Text(store.t("restoreDetail")) }
    }
}
struct PeriodReport: View {
    @EnvironmentObject var store: Store
    @State private var start = Calendar.current.date(byAdding:.day,value:-30,to:Date()) ?? Date()
    @State private var end = Date()
    var body: some View {
        let entries = store.ledger.entries.filter {$0.date >= Calendar.current.startOfDay(for:start) && Calendar.current.startOfDay(for:$0.date) <= Calendar.current.startOfDay(for:end)}
        List {
            DatePicker(store.l("From","Başlangıç"),selection:$start,in:...end,displayedComponents:.date)
            DatePicker(store.l("To","Bitiş"),selection:$end,in:start...Date(),displayedComponents:.date)
            Section { LabeledContent(store.t("spent"),value:store.money(entries.filter {$0.kind == .expense}.reduce(0) {$0+$1.amount})); LabeledContent(store.t("income"),value:store.money(entries.filter {$0.kind == .income}.reduce(0) {$0+$1.amount})); LabeledContent(store.l("Transactions","İşlemler"),value:String(entries.count)) }
            Section(store.t("categories")) { ForEach(Category.allCases) { c in LabeledContent(store.t(c.rawValue),value:store.money(entries.filter {$0.kind == .expense && $0.category == c && $0.customCategoryID == nil}.reduce(0) {$0+$1.amount})) }; CustomCategoryReport(entries:entries) }
            ForEach(entries.sorted {$0.date>$1.date}) { EntryRow(entry:$0,hidden:false) }
        }.navigationTitle(store.l("Custom date report","Özel tarih raporu"))
    }
}
struct WrappedCard: View {
    let title: String
    let amount: String
    let count: String
    let category: String
    let days: String
    let footer: String
    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            Text("LOGLET").font(.caption.bold()).tracking(4)
            Text("Wrapped").font(.system(size:44,weight:.heavy,design:.rounded))
            Text(title).font(.headline).foregroundStyle(Palette.mint)
            Divider().overlay(Palette.mint.opacity(0.5))
            Text(amount).font(.system(size:32,weight:.bold,design:.rounded)).minimumScaleFactor(0.5).lineLimit(1)
            Text(count).font(.headline)
            Text(category).font(.headline)
            Text(days).font(.headline)
            Spacer(minLength:10)
            Text(footer).font(.caption).foregroundStyle(Palette.mint)
        }.padding(28).frame(width:330,height:420,alignment:.topLeading).foregroundStyle(.white).background(Palette.ink,in:RoundedRectangle(cornerRadius:28))
    }
}
struct WrappedView: View {
    @EnvironmentObject var store: Store
    @State private var annual = false
    @State private var date = Date()
    @State private var hideAmounts = true
    @State private var file: URL?
    var card: WrappedCard {
        let cal = Calendar.current
        let interval = cal.dateInterval(of:annual ? .year : .month,for:date)!
        let entries = store.ledger.entries.filter {interval.contains($0.date) && $0.kind == .expense && $0.date <= Date()}
        let total = entries.reduce(Decimal.zero) {$0+$1.amount}
        let grouped = Dictionary(grouping:entries,by:{store.categoryName($0)}).mapValues {$0.reduce(Decimal.zero) {$0+$1.amount}}
        let name = grouped.max(by:{$0.value<$1.value})?.key ?? "—"
        return WrappedCard(title:date.formatted(annual ? .dateTime.year().locale(store.locale) : .dateTime.month(.wide).year().locale(store.locale)),amount:hideAmounts ? "••••" : store.money(total),count:store.l("Expenses","Harcamalar") + " · \(entries.count)",category:store.l("Top category","En çok harcanan kategori") + " · " + name,days:store.l("No-spend days","Harcamasız günler") + " · \(store.ledger.noSpendDays(from:interval.start,through:min(Date(),cal.date(byAdding:.day,value:-1,to:interval.end) ?? Date())))",footer:store.l("Private by design.","Tasarım gereği gizli."))
    }
    var body: some View {
        ScrollView { VStack(spacing:18) {
            Picker(store.l("Period","Dönem"),selection:$annual) { Text(store.l("Monthly","Aylık")).tag(false); Text(store.l("Yearly","Yıllık")).tag(true) }.pickerStyle(.segmented)
            DatePicker(store.t("date"),selection:$date,in:...Date(),displayedComponents:.date)
            Toggle(store.l("Hide amounts","Tutarları gizle"),isOn:$hideAmounts)
            card
            Button(store.l("Prepare share card","Paylaşım kartı hazırla")) { render() }.modifier(NativeActionStyle())
            if let file { ShareLink(item:file) }
        }.padding() }.navigationTitle("Loglet Wrapped").onChange(of:annual) {_,_ in file = nil}.onChange(of:date) {_,_ in file = nil}.onChange(of:hideAmounts) {_,_ in file = nil}
    }
    @MainActor func render() {
        let renderer = ImageRenderer(content:card); renderer.scale = 3
        if let data = renderer.uiImage?.pngData() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("Loglet-Wrapped-\(UUID().uuidString).png")
            do { try data.write(to:url,options:[.atomic,.completeFileProtection]); file = url } catch {store.error = true}
        }
    }
}
struct LogletHelp: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section(store.l("Getting started","Başlangıç")) { Text(store.l("Set a monthly budget and payday in Settings. Add expenses or income from Home. Reports show the current budget cycle.","Ayarlardan aylık bütçeni ve ödeme gününü belirle. Ana ekrandan harcama veya gelir ekle. Raporlar mevcut bütçe dönemini gösterir.")) }
            Section(store.l("Planning","Planlama")) { Text(store.l("Recurring payments are posted when the app opens. Installments keep the original total. Mark recurring payments as subscriptions to see annual cost.","Tekrarlayan ödemeler uygulama açıldığında işlenir. Taksitler toplam tutarı korur. Yıllık maliyeti görmek için tekrarlayan ödemeyi abonelik olarak işaretle.")) }
            Section(store.l("Transactions","İşlemler")) { Text(store.l("Add tags, receipts and categories in the editor. OCR suggestions must be checked before saving. Refunds are linked income entries; expense reports show gross spending.","Düzenleyicide etiket, fiş ve kategori ekle. OCR önerilerini kaydetmeden kontrol et. İadeler bağlantılı gelir kayıtlarıdır; harcama raporları brüt harcamayı gösterir.")) }
            Section(store.l("Backups and privacy","Yedekler ve gizlilik")) { Text(store.l("JSON includes all local ledger data. CSV includes transactions only. Export JSON before changing app identifiers or reinstalling.","JSON tüm yerel bütçe verilerini içerir. CSV yalnızca işlemleri içerir. Paket kimliği değişiminden veya yeniden yüklemeden önce JSON dışa aktar.")) }
            Link(destination:URL(string:"https://github.com/2xytalha/Loglet/issues/new")!) { MenuTile(title:store.l("Feedback and bugs","Geri bildirim ve hatalar"),symbol:"bubble.left.and.bubble.right",color:.teal) }
        }.navigationTitle(store.l("Help and guide","Yardım ve rehber"))
    }
}


struct LogletTheme {
    let accent: Color
    let start: Color
    let end: Color
}
func themeColors(_ name: String) -> LogletTheme {
    switch name {
    case "blue": return .init(accent:.blue,start:Color(red:0.09,green:0.23,blue:0.50),end:Color(red:0.15,green:0.40,blue:0.72))
    case "ocean": return .init(accent:.teal,start:Color(red:0.04,green:0.25,blue:0.42),end:Color(red:0.05,green:0.48,blue:0.52))
    case "midnight": return .init(accent:.indigo,start:Color(red:0.09,green:0.12,blue:0.25),end:Color(red:0.24,green:0.23,blue:0.48))
    case "orange": return .init(accent:.orange,start:Color(red:0.46,green:0.23,blue:0.08),end:Color(red:0.65,green:0.38,blue:0.12))
    case "sunset": return .init(accent:.orange,start:Color(red:0.48,green:0.16,blue:0.20),end:Color(red:0.72,green:0.33,blue:0.16))
    case "purple": return .init(accent:.purple,start:Color(red:0.29,green:0.12,blue:0.44),end:Color(red:0.45,green:0.20,blue:0.62))
    case "lavender": return .init(accent:.purple,start:Color(red:0.28,green:0.18,blue:0.46),end:Color(red:0.48,green:0.31,blue:0.64))
    case "pink": return .init(accent:.pink,start:Color(red:0.43,green:0.13,blue:0.32),end:Color(red:0.66,green:0.27,blue:0.45))
    default: return .init(accent:Palette.accent,start:Palette.ink,end:Color(red:0.13,green:0.43,blue:0.31))
    }
}
extension Store {
    func colorName(_ code: String) -> String {
        switch code {
        case "green": return l("Green","Yeşil")
        case "blue": return l("Blue","Mavi")
        case "purple": return l("Purple","Mor")
        case "orange": return l("Orange","Turuncu")
        case "pink": return l("Pink","Pembe")
        case "red": return l("Red","Kırmızı")
        case "ocean": return l("Ocean","Okyanus")
        case "midnight": return l("Midnight","Gece yarısı")
        case "sunset": return l("Sunset","Gün batımı")
        case "lavender": return l("Lavender","Lavanta")
        default: return code
        }
    }
}
struct MenuIcon: View {
    let symbol: String
    let color: Color
    var body: some View {
        Image(systemName:symbol).font(.system(size:16,weight:.semibold))
            .foregroundStyle(color).frame(width:36,height:36)
            .background(color.opacity(0.14),in:RoundedRectangle(cornerRadius:11))
            .accessibilityHidden(true)
    }
}
struct MenuTile: View {
    let title: String
    let symbol: String
    let color: Color
    var destructive = false
    var body: some View {
        HStack(spacing:12) {
            MenuIcon(symbol:symbol,color:color)
            Text(title).font(.body).foregroundStyle(destructive ? Color.red : Color.primary)
            Spacer(minLength:0)
        }.padding(.vertical,3).contentShape(Rectangle()).accessibilityElement(children:.combine)
    }
}
struct ColorPalettePicker: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    let keys: [String]
    @Binding var selection: String
    let isTheme: Bool
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack { Text(title).font(.body); Spacer(); Text(store.colorName(selection)).font(.subheadline).foregroundStyle(.secondary) }
            LazyVGrid(columns:[GridItem(.adaptive(minimum:82),spacing:8)],spacing:8) {
                ForEach(keys,id:\.self) { key in
                    let swatch = isTheme ? themeColors(key).accent : categoryTint(key)
                    let selected = selection == key
                    Button {
                        selection = key; store.selectionFeedback()
                    } label: {
                        VStack(spacing:7) {
                            Circle().fill(isTheme ? AnyShapeStyle(LinearGradient(colors:[themeColors(key).start,themeColors(key).end],startPoint:.topLeading,endPoint:.bottomTrailing)) : AnyShapeStyle(swatch)).frame(width:28,height:28)
                                .overlay { Image(systemName:"checkmark").font(.system(size:12,weight:.bold)).foregroundStyle(.white).shadow(color:.black.opacity(0.5),radius:1).scaleEffect(reduceMotion || selected ? 1 : 0.65).opacity(selected ? 1 : 0).animation(reduceMotion ? nil : LogletMotion.pop,value:selected) }
                            Text(store.colorName(key)).font(.caption).foregroundStyle(.primary).lineLimit(2).multilineTextAlignment(.center)
                        }.frame(maxWidth:.infinity,minHeight:65)
                            .background(Color(uiColor:.tertiarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:12))
                            .overlay { RoundedRectangle(cornerRadius:12).strokeBorder(selected ? swatch : Color.secondary.opacity(0.12),lineWidth:selected ? 2 : 1) }
                    }.buttonStyle(MotionPressStyle()).accessibilityLabel(store.colorName(key)).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }.padding(.vertical,6)
    }
}
struct DeveloperAvatar: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ZStack {
            Circle().fill(store.accent.opacity(0.15))
            if let photo = UIImage(named:"DeveloperAvatar") {
                Image(uiImage:photo).resizable().scaledToFill()
            } else {
                Text("TA").font(.title.bold()).foregroundStyle(store.accent)
            }
        }.frame(width:92,height:92).clipShape(Circle()).overlay { Circle().strokeBorder(store.accent.opacity(0.25),lineWidth:2) }.accessibilityHidden(true)
    }
}
struct BudgetHero: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let summary: Summary
    let date: Date
    let hidden: Bool
    var body: some View {
        let theme = themeColors(store.ledger.options.accent)
        let ratio = min(1,max(0,NSDecimalNumber(decimal:summary.spent/max(1,summary.budget+summary.income)).doubleValue))
        VStack(alignment:.leading,spacing:16) {
            HStack {
                Label(store.t("remaining"),systemImage:"wallet.bifold").font(.subheadline.weight(.semibold))
                Spacer()
                Text(store.date(summary.cycle.start) + " – " + store.date(Calendar.current.date(byAdding:.day,value:-1,to:summary.cycle.end) ?? summary.cycle.end)).font(.caption)
            }.foregroundStyle(.white.opacity(0.86))
            Text(hidden ? "••••" : store.money(summary.available)).font(.system(size:44,weight:.bold,design:.rounded)).monospacedDigit().minimumScaleFactor(0.4).lineLimit(1).contentTransition(hidden || reduceMotion ? .identity : .numericText()).animation(hidden || reduceMotion ? nil : LogletMotion.settle,value:summary.available).foregroundStyle(.white).accessibilityLabel(store.t("remaining") + ": " + (hidden ? store.t("hidden") : store.money(summary.available)))
            if !hidden {
                MotionProgress(value:ratio,tint:.white,track:.white.opacity(0.22)).accessibilityLabel(store.t("spent"))
                HStack {
                    Text(store.t("budget")).font(.caption)
                    Spacer()
                    Text(store.money(summary.budget)).font(.subheadline.weight(.semibold).monospacedDigit()).contentTransition(reduceMotion ? .identity : .numericText()).animation(reduceMotion ? nil : LogletMotion.settle,value:summary.budget)
                }.foregroundStyle(.white.opacity(0.9))
            }
            HStack(spacing:8) {
                Image(systemName:"calendar.badge.clock")
                Text(store.l("Next budget day","Maaş / bütçe günü")).font(.caption.weight(.medium))
                Spacer()
                Text(summary.paydayCountdown(from:date).formatted(.number.locale(store.locale)) + " " + store.l("Days","Gün")).font(.subheadline.bold().monospacedDigit()).contentTransition(reduceMotion ? .identity : .numericText()).animation(reduceMotion ? nil : LogletMotion.settle,value:summary.paydayCountdown(from:date))
            }.padding(12).foregroundStyle(.white).background(.white.opacity(0.13),in:RoundedRectangle(cornerRadius:13))
        }.padding(20).background {
            RoundedRectangle(cornerRadius:25).fill(LinearGradient(colors:[theme.start,theme.end],startPoint:.topLeading,endPoint:.bottomTrailing))
        }
    }
}
struct DashboardMetric: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    let value: String
    let icon: String
    let color: Color
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            Image(systemName:icon).font(.system(size:16,weight:.semibold)).foregroundStyle(color).frame(width:35,height:35).background(color.opacity(0.13),in:RoundedRectangle(cornerRadius:11))
            Text(title).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Text(value).font(.title3.bold().monospacedDigit()).minimumScaleFactor(0.45).lineLimit(1).contentTransition(reduceMotion || value == "••••" ? .identity : .numericText()).animation(reduceMotion || value == "••••" ? nil : LogletMotion.settle,value:value)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(14).background(.background,in:RoundedRectangle(cornerRadius:18)).accessibilityElement(children:.combine)
    }
}
struct QuickPanel: View {
    @EnvironmentObject var store: Store
    let quick: (Entry)->Void
    var frequent: [Entry] {
        let cutoff = Calendar.current.date(byAdding:.day,value:-90,to:Date()) ?? Date()
        let candidates = store.ledger.entries.filter {$0.kind == .expense && $0.date >= cutoff && $0.refundOf == nil}
        let groups = Dictionary(grouping:candidates) { e in e.category.rawValue + "|" + (e.customCategoryID?.uuidString ?? "") + "|" + e.note.lowercased().trimmingCharacters(in:.whitespacesAndNewlines) }
        return Array(groups.values.filter {$0.count >= 2}.sorted {$0.count > $1.count}.compactMap {$0.max(by:{$0.date<$1.date})}.prefix(4))
    }
    var body: some View {
        let favorites = Array((store.ledger.options.favorites ?? []).prefix(6).map(\.entry))
        if !favorites.isEmpty || !frequent.isEmpty {
            VStack(alignment:.leading,spacing:12) {
                Text(store.l("Quick entries","Hızlı işlemler")).font(.headline)
                if !favorites.isEmpty { Text(store.l("Favorites","Favoriler")).font(.caption).foregroundStyle(.secondary); chips(favorites) }
                if !frequent.isEmpty { Text(store.l("Frequent expenses","Sık yapılan harcamalar")).font(.caption).foregroundStyle(.secondary); chips(frequent) }
            }.padding(16).background(.background,in:RoundedRectangle(cornerRadius:20))
        }
    }
    func chips(_ entries: [Entry]) -> some View {
        ScrollView(.horizontal,showsIndicators:false) {
            HStack(spacing:8) { ForEach(Array(entries.enumerated()),id:\.offset) { _, e in
                Button { store.selectionFeedback(); quick(e) } label: {
                    VStack(alignment:.leading,spacing:6) {
                        Image(systemName:store.customCategory(e)?.symbol ?? e.category.symbol).foregroundStyle(store.accent)
                        Text(e.note.isEmpty ? store.categoryName(e):e.note).font(.caption.weight(.medium)).lineLimit(1)
                        Text(store.money(e.amount)).font(.caption.bold()).lineLimit(1)
                    }.frame(width:108,alignment:.leading).padding(10).background(store.accent.opacity(0.09),in:RoundedRectangle(cornerRadius:12))
                }.buttonStyle(MotionPressStyle())
            } }
        }
    }
}
struct DailySpend: Identifiable {
    let date: Date
    let amount: Decimal
    var id: Date { date }
}
struct SpendingBars: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let entries: [Entry]
    let start: Date
    let days: Int
    @State private var selection: Date?
    var data: [DailySpend] {
        let cal = Calendar.current
        let groups = Dictionary(grouping:entries.filter {$0.kind == .expense},by:{cal.startOfDay(for:$0.date)})
        return (0..<max(0,min(32,days))).compactMap { offset in
            guard let d = cal.date(byAdding:.day,value:offset,to:cal.startOfDay(for:start)) else {return nil}
            return DailySpend(date:d,amount:(groups[d] ?? []).reduce(Decimal.zero) {$0+$1.amount})
        }
    }
    var selected: DailySpend? { guard let selection else {return nil}; return data.first {Calendar.current.isDate($0.date,inSameDayAs:selection)} }
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            Chart {
                ForEach(data) { day in
                    BarMark(x:.value(store.t("date"),day.date,unit:.day),y:.value(store.t("amount"),NSDecimalNumber(decimal:day.amount).doubleValue))
                        .foregroundStyle(store.accent.opacity(selected == nil || selected?.id == day.id ? 1:0.32)).cornerRadius(4)
                }
                if let selected { RuleMark(x:.value(store.t("date"),selected.date,unit:.day)).foregroundStyle(.secondary.opacity(0.6)).lineStyle(StrokeStyle(lineWidth:1,dash:[3,3])) }
            }.chartXSelection(value:$selection)
            .chartXAxis { AxisMarks(values:.stride(by:.day,count:days>10 ? 7:1)) { AxisGridLine(); AxisValueLabel(format:.dateTime.day()) } }
            .frame(height:days>10 ? 185:125)
            .animation(reduceMotion ? nil : LogletMotion.soft,value:data.map(\.amount))
            .modifier(MotionArrival(delay:0.045))
            if let selected {
                VStack(alignment:.leading,spacing:7) {
                    LabeledContent(store.date(selected.date),value:store.money(selected.amount)).font(.subheadline.weight(.semibold)).monospacedDigit().contentTransition(reduceMotion ? .identity : .numericText()).animation(reduceMotion ? nil : LogletMotion.fade,value:selected.amount)
                    ForEach(entries.filter {$0.kind == .expense && Calendar.current.isDate($0.date,inSameDayAs:selected.date)}.sorted {$0.amount>$1.amount}) { e in
                        HStack { Text(e.note.isEmpty ? store.categoryName(e):e.note).lineLimit(1); Spacer(); Text(store.money(e.amount)).monospacedDigit() }.font(.caption)
                    }
                }.padding(10).background(store.accent.opacity(0.08),in:RoundedRectangle(cornerRadius:10))
            } else { Text(store.l("Touch the chart to view transactions.","İşlemleri görmek için grafiğe dokun.")).font(.caption).foregroundStyle(.secondary) }
        }.onChange(of:start) {_,_ in selection = nil}
    }
}
struct SavingsTips: View {
    @EnvironmentObject var store: Store
    let summary: Summary
    var body: some View {
        let groups = Dictionary(grouping:summary.entries.filter {$0.kind == .expense},by:{store.categoryName($0)}).mapValues {$0.reduce(Decimal.zero) {$0+$1.amount}}
        VStack(alignment:.leading,spacing:12) {
            Label(store.l("Savings insights","Tasarruf önerileri"),systemImage:"lightbulb.fill").font(.headline).foregroundStyle(store.accent)
            if summary.spent == 0 {
                Text(store.l("Log expenses to get suggestions based on your own data.","Kendi verilerine dayalı öneriler için harcamalarını kaydet.")).font(.subheadline).foregroundStyle(.secondary)
            } else {
                if let top = groups.max(by:{$0.value<$1.value}) {
                    Text(store.l("Your biggest spending category","En çok harcadığın kategori") + ": " + top.key).font(.subheadline.weight(.semibold))
                    LabeledContent(store.l("If you reduce it by 10%","%10 azaltırsan"),value:store.money(Money.rounded(top.value/10))).font(.subheadline)
                }
                if summary.available < 0 {
                    Text(store.l("Spending exceeds your available budget. Review optional purchases.","Harcamaların mevcut bütçeni aşıyor. İsteğe bağlı alışverişleri gözden geçir.")).font(.subheadline).foregroundStyle(.orange)
                } else {
                    LabeledContent(store.l("Daily spending room","Günlük harcama payı"),value:store.money(summary.daily(from:Date()))).font(.subheadline)
                }
                Text(store.l("Estimates are calculated locally from your recorded expenses.","Tahminler kayıtlı harcamalarından cihazda hesaplanır.")).font(.caption).foregroundStyle(.secondary)
            }
        }.padding(16).background(.background,in:RoundedRectangle(cornerRadius:20))
    }
}
struct WishlistView: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var name = ""
    @State private var price = ""
    @State private var editing: UUID?
    var items: [WishItem] {store.ledger.options.wishlist ?? []}
    var value: Decimal? {Money.parse(price,locale:store.locale)}
    var body: some View {
        let s = Summary(ledger:store.ledger)
        let total = items.filter {!$0.purchased}.reduce(Decimal.zero) {$0+$1.price}
        List {
            Section {
                DetailHero(title:store.l("Wishlist total","İstek listesi toplamı"),value:store.money(total),symbol:"cart",color:.orange).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section {
                LabeledContent(store.t("remaining"),value:store.money(s.available))
                LabeledContent(store.l("Remaining after wishlist","İstek listesi sonrası kalan"),value:store.money(s.available-total)).foregroundStyle(s.available >= total ? Color.primary : Color.red)
                if total > 0 { MotionProgress(value:min(1,max(0,NSDecimalNumber(decimal:max(0,s.available)/total).doubleValue)),tint:store.accent).accessibilityLabel(store.t("remaining")) }
            }
            Section(store.l("Shopping wishlist","Alışveriş istek listesi")) {
                if items.isEmpty { DetailEmpty(symbol:"cart",title:store.t("empty"),color:.orange) }
                ForEach(items) { item in
                    HStack(alignment:.center,spacing:12) {
                        Button { store.changeExtras { ex in if let i = ex.wishlist?.firstIndex(where:{$0.id == item.id}) { ex.wishlist?[i].purchased.toggle() } }; store.selectionFeedback() } label: {Image(systemName:item.purchased ? "checkmark.circle.fill":"circle").font(.title2).foregroundStyle(store.accent).contentTransition(reduceMotion ? .identity : .symbolEffect(.replace)).animation(reduceMotion ? nil : LogletMotion.pop,value:item.purchased)}.buttonStyle(.borderless)
                        VStack(alignment:.leading,spacing:5) {
                            Text(item.name).font(.headline).strikethrough(item.purchased).animation(reduceMotion ? nil : LogletMotion.fade,value:item.purchased)
                            Text(store.money(item.price)).font(.subheadline)
                            if !item.purchased { Text(s.canAfford(item.price) ? store.l("Within budget","Bütçeye uygun"):store.l("Over budget","Bütçeyi aşıyor")).font(.caption).foregroundStyle(s.canAfford(item.price) ? Color.green:Color.orange) }
                        }
                        Spacer()
                        Button {editing = item.id; name = item.name; price = NSDecimalNumber(decimal:item.price).stringValue.replacingOccurrences(of:".",with:store.locale.decimalSeparator ?? ".")} label: {Image(systemName:"pencil")}.buttonStyle(.borderless).accessibilityLabel(store.l("Edit","Düzenle"))
                    }
                }.onDelete { offsets in store.changeExtras {ex in var all = ex.wishlist ?? []; all.remove(atOffsets:offsets); ex.wishlist = all} }
            }
            Section(editing == nil ? store.l("Add item","Ürün ekle"):store.l("Edit","Düzenle")) {
                TextField(store.l("Name","Ad"),text:$name)
                TextField(store.t("amount"),text:$price).keyboardType(.decimalPad)
                Button {save()} label: {MenuTile(title:store.t("save"),symbol:"checkmark",color:store.accent)}.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || !(value.map {Money.valid($0)} ?? false))
                if editing != nil {Button(store.t("cancel")) {editing = nil; name = ""; price = ""}}
            }
            Text(store.l("Marking an item purchased does not create a transaction.","Ürünü alındı işaretlemek işlem oluşturmaz.")).font(.caption).foregroundStyle(.secondary)
        }.navigationTitle(store.l("Shopping wishlist","Alışveriş istek listesi"))
    }
    func save() {
        guard let value,Money.valid(value) else {return}
        let n = String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(100)); guard !n.isEmpty else {return}
        store.changeExtras {ex in
            var all = ex.wishlist ?? []
            if let editing,let i = all.firstIndex(where:{$0.id == editing}) {all[i].name = n; all[i].price = value}
            else {all.append(WishItem(name:n,price:value))}
            ex.wishlist = all
        }
        store.successFeedback(); editing = nil; name = ""; price = ""
    }
}
struct SubscriptionSimulator: View {
    @EnvironmentObject var store: Store
    @State private var chosen = Set<UUID>()
    var plans: [PaymentPlan] {store.ledger.options.plans.filter {$0.subscription == true && $0.kind == .expense && $0.remaining != 0}}
    var body: some View {
        let saving = plans.filter {chosen.contains($0.id)}.reduce(Decimal.zero) {$0+store.ledger.subscriptionAnnual($1)}
        let annual = plans.reduce(Decimal.zero) {$0+store.ledger.subscriptionAnnual($1)}
        List {
            Section {
                DetailHero(title:store.l("Annual savings","Yıllık tasarruf"),value:store.money(saving),symbol:"chart.line.uptrend.xyaxis",color:.purple).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section {
                LabeledContent(store.l("Monthly equivalent","Aylık karşılığı"),value:store.money(saving/12))
                LabeledContent(store.l("Annual cost after cancellation","İptal sonrası yıllık maliyet"),value:store.money(annual-saving))
                if annual > 0 { MotionProgress(value:min(1,max(0,NSDecimalNumber(decimal:saving/annual).doubleValue)),tint:store.accent).accessibilityLabel(store.l("Annual savings","Yıllık tasarruf")) }
            }
            Section(store.l("Select subscriptions to simulate","Simüle edilecek abonelikleri seç")) {
                if plans.isEmpty { Text(store.t("empty")).foregroundStyle(.secondary) }
                else { Button { chosen = chosen.count == plans.count ? [] : Set(plans.map(\.id)) } label: { MenuTile(title:chosen.count == plans.count ? store.l("Clear selection","Seçimi temizle") : store.l("Select all","Tümünü seç"),symbol:"checklist",color:.purple) } }
                ForEach(plans) { p in
                    Toggle(isOn:Binding(get:{chosen.contains(p.id)},set:{v in if v {chosen.insert(p.id)} else {chosen.remove(p.id)}; store.selectionFeedback()})) {
                        VStack(alignment:.leading) {Text(p.name); Text(store.money(store.ledger.subscriptionAnnual(p)) + " / " + store.l("Year","Yıl")).font(.caption).foregroundStyle(.secondary)}
                    }
                }
            }
            Text(store.l("This is a simulation. No subscriptions or transactions are changed.","Bu bir simülasyondur. Abonelikler veya işlemler değişmez.")).font(.caption).foregroundStyle(.secondary)
        }.navigationTitle(store.l("Subscription simulator","Abonelik simülatörü"))
    }
}
struct TopExpenses: View {
    @EnvironmentObject var store: Store
    let summary: Summary
    var body: some View {
        if !summary.largestExpenses.isEmpty {
            VStack(alignment:.leading,spacing:10) {
                Text(store.l("Top 10 expenses","En büyük 10 harcama")).font(.headline)
                ForEach(Array(summary.largestExpenses.enumerated()),id:\.offset) { index,e in
                    HStack(spacing:8) {Text("\(index+1)").font(.caption.bold().monospacedDigit()).foregroundStyle(.secondary).frame(width:22); EntryRow(entry:e,hidden:false)}
                    if index+1<summary.largestExpenses.count {Divider()}
                }
            }.padding(16).background(.background,in:RoundedRectangle(cornerRadius:20))
        }
    }
}
struct BackupReminderView: View {
    @EnvironmentObject var store: Store
    @AppStorage("backupReminderDays") private var days = 0
    @State private var denied = false
    var body: some View {
        Form {
            Picker(store.l("Backup reminder","Yedekleme hatırlatıcısı"),selection:Binding(get:{days},set:{schedule($0)})) {
                Text(store.l("Off","Kapalı")).tag(0)
                ForEach([7,14,30],id:\.self) { d in Text("\(d) " + store.l("Days","Gün")).tag(d) }
            }
            Text(store.l("Reminders are local. Export JSON in Settings to keep a backup outside the app.","Hatırlatmalar yereldir. Uygulama dışında yedek tutmak için Ayarlar'dan JSON dışa aktar.")).font(.caption).foregroundStyle(.secondary)
        }.navigationTitle(store.l("Backup reminder","Yedekleme hatırlatıcısı")).alert(store.l("Permission unavailable","İzin kullanılamıyor"),isPresented:$denied) {Button(store.t("ok")) {}}
    }
    func schedule(_ new: Int) {
        Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            if new == 0 { center.removePendingNotificationRequests(withIdentifiers:["loglet-backup"]); days = 0; return }
            guard (try? await center.requestAuthorization(options:[.alert,.sound])) == true else {denied = true; return}
            let content = UNMutableNotificationContent()
            content.title = store.l("Backup reminder","Yedekleme hatırlatıcısı")
            content.body = store.l("Export a JSON copy of your Loglet records.","Loglet kayıtlarının JSON kopyasını dışa aktar.")
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval:Double(new)*86400,repeats:true)
            do {try await center.add(UNNotificationRequest(identifier:"loglet-backup",content:content,trigger:trigger)); days = new} catch {denied = true}
        }
    }
}
struct GitHubRelease: Decodable {
    let tag_name: String
    let html_url: String
}
struct UpdatesView: View {
    @EnvironmentObject var store: Store
    @State private var checking = false
    @State private var latest: GitHubRelease?
    @State private var failed = false
    var current: String {Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "1.3.0"}
    var newer: Bool {guard let latest else {return false}; return latest.tag_name.trimmingCharacters(in:CharacterSet(charactersIn:"vV")).compare(current,options:.numeric) == .orderedDescending}
    var body: some View {
        Form {
            LabeledContent(store.l("Installed version","Yüklü sürüm"),value:current)
            Button {Task {await check()}} label: { HStack {MenuTile(title:store.l("Check for updates","Güncelleme kontrolü"),symbol:"arrow.triangle.2.circlepath",color:.blue); if checking {ProgressView()} } }.disabled(checking)
            if let latest {
                LabeledContent(store.l("Latest version","Son sürüm"),value:latest.tag_name)
                Text(newer ? store.l("Update available","Güncelleme mevcut"):store.l("You are up to date","Güncel sürümdesin")).foregroundStyle(newer ? store.accent:.secondary)
                if let url = URL(string:latest.html_url),url.scheme == "https",url.host == "github.com" {Link(store.l("Open release page","Sürüm sayfasını aç"),destination:url)}
            }
            if failed {Text(store.l("Could not check for updates.","Güncellemeler kontrol edilemedi.")).foregroundStyle(.secondary)}
            Text(store.l("Only contacts GitHub when you check. No financial data is sent.","Yalnızca kontrol ettiğinde GitHub'a bağlanır. Finansal veri gönderilmez.")).font(.caption).foregroundStyle(.secondary)
        }.navigationTitle(store.l("Check for updates","Güncelleme kontrolü"))
    }
    @MainActor func check() async {
        checking = true; failed = false; latest = nil
        defer {checking = false}
        do {
            var request = URLRequest(url:URL(string:"https://api.github.com/repos/2xytalha/Loglet/releases/latest")!)
            request.timeoutInterval = 15; request.setValue("application/vnd.github+json",forHTTPHeaderField:"Accept")
            let (data,response) = try await URLSession.shared.data(for:request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {throw URLError(.badServerResponse)}
            latest = try JSONDecoder().decode(GitHubRelease.self,from:data)
        } catch {failed = true}
    }
}
struct VersionHistory: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section("1.6.0") { MenuTile(title:store.l("Motion update","Animasyon güncellemesi"),symbol:"sparkles",color:store.accent); Text(store.l("Native spring animations and smoother visual feedback.","Native yay animasyonları ve daha akıcı görsel geri bildirim.")) }
            Section("1.5.2") { MenuTile(title:store.t("import"),symbol:"doc.badge.plus",color:.blue); Text(store.l("Backup import and restore improvements.","Yedek içe aktarma ve geri yükleme iyileştirmeleri.")) }
            Section("1.5.1") { MenuTile(title:store.t("restore"),symbol:"externaldrive.badge.checkmark",color:.blue); Text(store.l("Backup import and restore improvements.","Yedek içe aktarma ve geri yükleme iyileştirmeleri.")) }
            Section("1.5.0") { MenuTile(title:store.l("Color palettes and unified menus","Renk paletleri ve tutarlı menüler"),symbol:"paintpalette",color:.purple) }
            Section("1.4.0") { MenuTile(title:store.l("Color palettes and unified menus","Renk paletleri ve tutarlı menüler"),symbol:"paintpalette",color:.purple); Text(store.l("New onboarding, transaction places, wishlist and subscription improvements.","Yeni ilk kurulum, işlem konumları, istek listesi ve abonelik iyileştirmeleri.")) }
            Section("1.3.0") {
                Label(store.l("New dashboard and grouped menus","Yeni ana ekran ve gruplandırılmış menüler"),systemImage:"sparkles")
                Text(store.l("Language direction, named colors, themes, quick entries and haptics.","Dil yönü, renk adları, temalar, hızlı işlemler ve titreşimler."))
                Text(store.l("Wishlist, savings insights, payday countdown, interactive charts and top expenses.","İstek listesi, tasarruf önerileri, maaş günü sayacı, etkileşimli grafikler ve en büyük harcamalar."))
                Text(store.l("Subscription simulator, backup reminders and update check.","Abonelik simülatörü, yedek hatırlatmaları ve güncelleme kontrolü."))
            }
            Section("1.2.0") {Text(store.l("Receipts, OCR, categories, tags, favorites, refunds, reports and local backups.","Fişler, OCR, kategoriler, etiketler, favoriler, iadeler, raporlar ve yerel yedekler."))}
            Section("1.1.0") {Text(store.l("Recurring transactions, installments, wallets, goals, security and demo mode.","Tekrarlayan işlemler, taksitler, cüzdanlar, hedefler, güvenlik ve demo modu."))}
            Section("1.0.0") {Text(store.l("First release: manual budget and transaction tracking.","İlk sürüm: manuel bütçe ve işlem takibi."))}
            Link(destination:URL(string:"https://github.com/2xytalha/Loglet/releases")!) { MenuTile(title:store.l("All releases","Tüm sürümler"),symbol:"arrow.up.right.square",color:.blue) }
        }.navigationTitle(store.l("Version history","Sürüm geçmişi"))
    }
}

struct DetailHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    let value: String
    let symbol: String
    let color: Color
    var subtitle = ""
    var body: some View {
        VStack(alignment:.leading,spacing:13) {
            HStack {
                Image(systemName:symbol).font(.system(size:21,weight:.semibold)).frame(width:46,height:46).background(.white.opacity(0.15),in:RoundedRectangle(cornerRadius:14))
                Spacer()
                Text(title).font(.subheadline.weight(.medium)).multilineTextAlignment(.trailing)
            }
            Text(value).font(.system(size:34,weight:.bold,design:.rounded)).monospacedDigit().minimumScaleFactor(0.4).lineLimit(1).contentTransition(reduceMotion ? .identity : .numericText()).animation(reduceMotion ? nil : LogletMotion.settle,value:value)
            if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.86)) }
        }.foregroundStyle(.white).padding(19).frame(maxWidth:.infinity,alignment:.leading)
            .background(LinearGradient(colors:[color.opacity(0.82),color.opacity(0.43)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:23)).background(Color.black,in:RoundedRectangle(cornerRadius:23))
            .modifier(MotionArrival())
    }
}
struct DetailRow: View {
    let title: String
    let value: String
    let symbol: String
    let color: Color
    var subtitle = ""
    var body: some View {
        HStack(spacing:12) {
            MenuIcon(symbol:symbol,color:color)
            VStack(alignment:.leading,spacing:4) {
                Text(title).font(.body.weight(.medium)).foregroundStyle(.primary).lineLimit(2)
                if !subtitle.isEmpty { Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2) }
            }
            Spacer(minLength:8)
            Text(value).font(.subheadline.weight(.semibold).monospacedDigit()).foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.6)
        }.padding(.vertical,5).contentShape(Rectangle()).accessibilityElement(children:.combine)
    }
}
struct DetailEmpty: View {
    let symbol: String
    let title: String
    let color: Color
    var body: some View {
        VStack(spacing:10) {
            MenuIcon(symbol:symbol,color:color)
            Text(title).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth:.infinity).padding(.vertical,20)
    }
}


// MARK: - Native motion system
// D3 Motion-inspired physical presets. No JS runtime, display link, or external dependency.
enum LogletMotion {
    static let settle = Animation.interpolatingSpring(mass:1,stiffness:280,damping:22,initialVelocity:0)
    static let soft = Animation.interpolatingSpring(mass:1,stiffness:260,damping:24,initialVelocity:0)
    static let pop = Animation.interpolatingSpring(mass:1,stiffness:520,damping:16,initialVelocity:0)
    static let fade = Animation.easeOut(duration:0.18)
}
struct MotionPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.97 : 1))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : LogletMotion.settle,value:configuration.isPressed)
    }
}
struct MotionArrival: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    var delay: Double = 0
    func body(content: Content) -> some View {
        content
            .opacity(reduceMotion || appeared ? 1 : 0)
            .offset(y:reduceMotion || appeared ? 0 : 6)
            .onAppear {
                guard !appeared else { return }
                withAnimation(reduceMotion ? nil : LogletMotion.soft.delay(delay)) { appeared = true }
            }
            .onChange(of:reduceMotion) { _, reduced in
                if reduced { appeared = true }
            }
    }
}
struct MotionProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    let value: Double
    let tint: Color
    var track: Color = Color.secondary.opacity(0.15)
    var height: CGFloat = 7
    private var fraction: Double { value.isFinite ? min(1,max(0,value)) : 0 }
    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment:.leading) {
                Capsule().fill(track)
                Capsule().fill(tint)
                    .frame(width:proxy.size.width * CGFloat(fraction))
                    .animation(reduceMotion ? nil : LogletMotion.settle,value:fraction)
            }.clipShape(Capsule())
        }
        .frame(height:height)
        .accessibilityRepresentation {
            ProgressView(value:fraction).accessibilityValue(fraction.formatted(.percent.precision(.fractionLength(0)).locale(locale)))
        }
    }
}
struct MotionPagination: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let step: Int
    let count: Int
    let accent: Color
    var body: some View {
        HStack(spacing:6) {
            ForEach(0..<count,id:\.self) { index in
                Capsule().fill(index == step ? accent : Color.secondary.opacity(0.22))
                    .frame(width:index == step ? 26 : 8,height:8)
            }
        }.animation(reduceMotion ? nil : LogletMotion.settle,value:step).accessibilityHidden(true)
    }
}
struct MotionSuccessPill: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    let title: String
    let accent: Color
    var body: some View {
        HStack(spacing:10) {
            Image(systemName:"checkmark.circle.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(accent)
                .scaleEffect(reduceMotion || appeared ? 1 : 0.72)
                .animation(reduceMotion ? nil : LogletMotion.pop,value:appeared)
            Text(title).font(.subheadline.weight(.semibold))
        }.padding(.horizontal,16).padding(.vertical,11)
            .background(.regularMaterial,in:Capsule())
            .overlay { Capsule().strokeBorder(accent.opacity(0.25),lineWidth:1) }
            .onAppear { appeared = true }
            .accessibilityElement(children:.combine)
    }
}
