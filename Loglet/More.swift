import SwiftUI
import UIKit
import Charts
import UniformTypeIdentifiers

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
                ForEach(store.ledger.options.customCategories ?? []) { c in
                    Button { editing = c.id; name = c.name; symbol = c.symbol; color = c.color } label: { Label(c.name,systemImage:c.symbol).foregroundStyle(categoryTint(c.color)) }
                }
            }
            Section(store.l("Edit category","Kategori düzenle")) {
                TextField(store.l("Name","Ad"),text:$name)
                Picker(store.l("Icon","Simge"),selection:$symbol) { ForEach(symbols,id:\.self) { Image(systemName:$0).tag($0) } }
                Picker(store.l("Color","Renk"),selection:$color) { ForEach(["green","blue","purple","orange","pink","red"],id:\.self) { Circle().fill(categoryTint($0)).frame(width:24,height:24).tag($0) } }
                Button(store.t("save")) {
                    let n = String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(80))
                    guard !n.isEmpty else { return }
                    var cat = CustomCategory(name:n,symbol:symbol,color:color); if let editing { cat.id = editing }
                    store.changeExtras { ex in var all = ex.customCategories ?? []; all.removeAll {$0.id == cat.id}; all.append(cat); ex.customCategories = all }
                    editing = nil; name = ""
                }.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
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
                LabeledContent(store.l("Annual cost","Yıllık maliyet"),value:store.money(plans.reduce(0) {$0+store.ledger.subscriptionAnnual($1)}))
                LabeledContent(store.l("Monthly equivalent","Aylık karşılığı"),value:store.money(plans.reduce(0) {$0+store.ledger.subscriptionAnnual($1)} / 12))
            }
            ForEach(plans) { p in
                Button { draft = PlanDraft(kind:.recurring,subscription:true,plan:p) } label: {
                    VStack(alignment:.leading) { LabeledContent(p.name,value:store.money(p.amount)); Text(store.date(p.next) + " · " + store.money(store.ledger.subscriptionAnnual(p)) + " / " + store.l("Year","Yıl")).font(.caption).foregroundStyle(.secondary) }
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
            Picker(store.l("Days","Gün"),selection:$days) { Text("7").tag(7); Text("30").tag(30); Text("90").tag(90) }.pickerStyle(.segmented)
            Section { LabeledContent(store.l("Scheduled expenses","Planlanan harcamalar"),value:store.money(expenses)); LabeledContent(store.l("Scheduled income","Planlanan gelir"),value:store.money(incomes)); LabeledContent(store.l("Current balance after scheduled payments","Planlı ödemeler sonrası mevcut bakiye"),value:store.money(s.available+incomes-expenses)); Text(store.l("Excludes new monthly budgets and unplanned transactions.","Yeni aylık bütçeler ve plansız işlemler dahil değildir.")).font(.caption).foregroundStyle(.secondary) }
            Section(store.l("Next payments","Sonraki ödemeler")) { ForEach(upcoming) { p in VStack(alignment:.leading) { LabeledContent(p.name,value:store.money(p.amount)); Text(store.date(p.next)).font(.caption).foregroundStyle(.secondary) } } }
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
            ProgressView(value:min(1,Double(days)/Double(max(1,goal)))).tint(store.accent)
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
                VStack(alignment:.leading) { EntryRow(entry:item.entry,hidden:false); Button(store.l("Restore","Geri yükle")) { store.restoreTrash(item.id) } }
            }
            if !items.isEmpty { Button(store.l("Empty trash","Çöp kutusunu boşalt"),role:.destructive) { clear = true } }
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
        do { try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.protectionKey:FileProtectionType.complete]); var values = URLResourceValues(); values.isExcludedFromBackup = true; try dir.setResourceValues(values); return dir } catch { return nil }
    }
    static var files: [URL] { guard let dir = folder else { return [] }; return ((try? FileManager.default.contentsOfDirectory(at:dir,includingPropertiesForKeys:nil)) ?? []).filter {$0.pathExtension == "json"}.sorted {$0.lastPathComponent > $1.lastPathComponent} }
    static func clear() { for url in files { try? FileManager.default.removeItem(at:url) } }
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
            Button(store.l("Create backup now","Şimdi yedekle")) { LocalSnapshots.writeDaily(store.ledger); files = LocalSnapshots.files }.disabled(store.demoMode)
            ForEach(files,id:\.self) { url in
                HStack { Button(url.deletingPathExtension().lastPathComponent) { pending = url; confirm = true }.disabled(store.demoMode); Spacer(); ShareLink(item:url).disabled(store.demoMode) }
            }
        }.navigationTitle(store.l("Local backups","Yerel yedekler")).confirmationDialog(store.t("restore"),isPresented:$confirm,titleVisibility:.visible) { Button(store.t("restore"),role:.destructive) {
            guard let pending else {return}; do { let l = try Transfer.decodeJSON(Data(contentsOf:pending)); store.save(l); files = LocalSnapshots.files } catch {store.error = true}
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
            Section(store.l("Backups and privacy","Yedekler ve gizlilik")) { Text(store.l("JSON includes all local ledger data. CSV includes transactions only. Export JSON before changing app identifiers or reinstalling. Demo data never replaces the real ledger.","JSON tüm yerel bütçe verilerini içerir. CSV yalnızca işlemleri içerir. Paket kimliği değişiminden veya yeniden yüklemeden önce JSON dışa aktar. Demo gerçek kayıtları değiştirmez.")) }
            Link(destination:URL(string:"https://github.com/2xytalha/Loglet/issues/new")!) { Label(store.l("Feedback and bugs","Geri bildirim ve hatalar"),systemImage:"bubble.left.and.bubble.right") }
        }.navigationTitle(store.l("Help and guide","Yardım ve rehber"))
    }
}
