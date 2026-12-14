import SwiftUI
import TechSeeGuru

/// The floors and rooms a scan can be in, edited by the user under
/// Settings > Floors and rooms and kept on the phone.
///
/// The Network screen's pickers offer them, and `GuruScan.prepare` gives the
/// picked floor number and room to the SDK. A floor is its number and nothing
/// else: the SDK takes the floor as an integer.
@MainActor
final class GuruLocationLists: ObservableObject {
    static let shared = GuruLocationLists()

    static let defaultFloors = [1, 2, 3]
    static let defaultRooms = ["Living room", "Kitchen", "Bedroom", "Office", "Hallway"]

    private enum Key {
        static let floors = "guru.floorNumbers"
        /// Where the floors were kept while each had a name as well.
        static let namedFloors = "guru.floors"
        static let rooms = "guru.rooms"
    }

    /// The floor numbers, in the order they were added. No two the same.
    @Published var floors: [Int] { didSet { save() } }
    /// Each name is exactly what its text field holds, empty included.
    @Published var rooms: [String] { didSet { save() } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Nothing saved yet means the defaults; a saved empty list stays empty.
        // Floors saved with names keep their numbers.
        floors = (defaults.array(forKey: Key.floors) as? [Int])
            ?? defaults.data(forKey: Key.namedFloors)
                .flatMap { try? JSONDecoder().decode([GuruFloor].self, from: $0) }?.map(\.number)
            ?? Self.defaultFloors
        rooms = defaults.stringArray(forKey: Key.rooms) ?? Self.defaultRooms
    }

    /// The floor numbers to offer. May be empty, and then a scan is given no
    /// floor and the SDK takes the account admin's default floor.
    var usableFloors: [Int] { floors }

    /// The rooms to offer, each exactly as typed: a name left empty is
    /// offered, and given to the SDK, empty. A name in the list twice is
    /// offered once. May be empty, and then a scan is given no room.
    var usableRooms: [String] {
        var seen = Set<String>()
        return rooms.filter { seen.insert($0).inserted }
    }

    var isDefault: Bool { floors == Self.defaultFloors && rooms == Self.defaultRooms }

    func addFloor() {
        floors.append((floors.max() ?? 0) + 1)
    }

    /// Gives a floor the number typed for it. Refused, and `false`, when
    /// another floor already has that number: the number is what tells two
    /// floors apart, and it is what the SDK is given and uploads.
    @discardableResult
    func setFloorNumber(at index: Int, to number: Int) -> Bool {
        guard floors.indices.contains(index) else { return false }
        guard number != floors[index] else { return true }
        guard !floors.contains(number) else { return false }
        floors[index] = number
        return true
    }

    func reset() {
        floors = Self.defaultFloors
        rooms = Self.defaultRooms
    }

    private func save() {
        defaults.set(floors, forKey: Key.floors)
        defaults.set(rooms, forKey: Key.rooms)
    }
}

/// Settings > Floors and rooms.
struct LocationListsScreen: View {
    @ObservedObject private var lists = GuruLocationLists.shared
    @State private var newRoom = ""

    var body: some View {
        Screen("Floors and rooms") {
            Text("The floors and rooms offered under \"Scan location\" and given to the SDK. "
                 + "A change takes effect on the next scan.")
                .font(.system(size: 13)).foregroundStyle(Palette.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            SectionTitle("Floors")
            Text("A floor is its number: a whole number, given to the SDK as it is, shown in "
                 + "the results and uploaded.")
                .font(.system(size: 12)).foregroundStyle(Palette.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 0) {
                ForEach(Array(lists.floors.enumerated()), id: \.element) { index, floor in
                    HStack(spacing: 10) {
                        FloorNumberField(number: floor) { lists.setFloorNumber(at: index, to: $0) }
                        deleteButton("Delete floor \(floor)") { lists.floors.remove(at: index) }
                    }
                    .padding(.vertical, 8)
                    Divider()
                }
                addButton("Add a floor") { lists.addFloor() }
            }
            .padding(.horizontal, 14)
            .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))

            if lists.floors.isEmpty {
                Text("With no floors, a scan is started with no floor: the SDK uses the "
                     + "account admin's default floor, or floor 1 if there is none.")
                    .font(.system(size: 12)).foregroundStyle(Palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            SectionTitle("Rooms").padding(.top, 10)
            VStack(spacing: 0) {
                ForEach(lists.rooms.indices, id: \.self) { index in
                    HStack(spacing: 10) {
                        TextField("Room name", text: Binding(
                            get: { lists.rooms.indices.contains(index) ? lists.rooms[index] : "" },
                            set: { if lists.rooms.indices.contains(index) { lists.rooms[index] = $0 } }
                        ))
                        .font(.system(size: 15))
                        deleteButton("Delete \(lists.rooms[index])") { lists.rooms.remove(at: index) }
                    }
                    .padding(.vertical, 8)
                    Divider()
                }
                HStack(spacing: 10) {
                    TextField("New room", text: $newRoom)
                        .font(.system(size: 15))
                        .onSubmit(addRoom)
                    Button(action: addRoom) {
                        Image(systemName: "plus.circle.fill").font(.system(size: 20))
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Palette.accent)
                    .disabled(trimmedNewRoom.isEmpty)
                    .opacity(trimmedNewRoom.isEmpty ? 0.4 : 1)
                    .accessibilityLabel("Add the room")
                }
                .padding(.vertical, 8)
            }
            .padding(.horizontal, 14)
            .background(Palette.tile, in: RoundedRectangle(cornerRadius: 14))

            if lists.usableRooms.isEmpty {
                Text("With no rooms, a scan is started with no room.")
                    .font(.system(size: 12)).foregroundStyle(Palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button("Reset to the defaults") { lists.reset() }
                .font(.system(size: 15, weight: .bold))
                .disabled(lists.isDefault)
                .padding(.top, 6)
        }
    }

    private var trimmedNewRoom: String { newRoom.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func addRoom() {
        guard !trimmedNewRoom.isEmpty else { return }
        lists.rooms.append(newRoom)
        newRoom = ""
    }

    private func deleteButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "minus.circle.fill").font(.system(size: 20))
                .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.accent)
        .accessibilityLabel(label)
    }

    private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: "plus.circle.fill")
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.accent)
    }
}

/// A floor's number, typed. Taken when the field is left or Return is
/// pressed, not on every key: the number is the row's identity, so taking
/// "1" on the way to "12" would rebuild the row under the keyboard.
///
/// Anything that is not a whole number, or a number another floor has, is
/// not taken and the field goes back to the floor's number.
private struct FloorNumberField: View {
    let number: Int
    let commit: (Int) -> Bool

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("Floor number", text: $text)
            .keyboardType(.numbersAndPunctuation)
            .font(.system(size: 15, weight: .semibold, design: .monospaced))
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(Palette.page, in: RoundedRectangle(cornerRadius: 8))
            .focused($isFocused)
            .onAppear { text = String(number) }
            .onChange(of: number) { _, new in text = String(new) }
            .onSubmit(take)
            .onChange(of: isFocused) { _, focused in if !focused { take() } }
            .accessibilityLabel("Floor number")
    }

    private func take() {
        let typed = Int(text.trimmingCharacters(in: .whitespacesAndNewlines))
        if let typed, commit(typed) { return }
        text = String(number)
    }
}
