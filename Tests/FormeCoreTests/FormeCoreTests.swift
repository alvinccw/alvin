import XCTest
@testable import FormeCore

final class FormeCoreTests: XCTestCase {
    func testMensRegularSize() {
        let size = FitEngine.make(.sample)
        XCTAssertEqual(size.letters, ["M"])
        XCTAssertEqual(size.waistInches, [32])
        XCTAssertEqual(size.inseamInches, 32)
        XCTAssertEqual(size.shoeUS, 9)
        XCTAssertEqual(size.shoeUK, 8)
        XCTAssertEqual(size.shoeEU, 42)
        XCTAssertEqual(size.shoeCM, 27)
    }

    func testShortHeavierManDropsASizeForHeight() {
        var profile = ShopperProfile.sample
        profile.heightCM = 160
        profile.weightKG = 70
        let size = FitEngine.make(profile)
        XCTAssertEqual(size.letters.first, "M")
    }

    func testWomensEstimate() {
        let profile = ShopperProfile(
            department: .womens,
            heightCM: 165,
            weightKG: 55,
            shoeSize: 8,
            shoeSystem: .us,
            shoeFit: .womens,
            budget: 180,
            marketID: "sg"
        )
        let size = FitEngine.make(profile)
        XCTAssertEqual(size.letters, ["S"])
        XCTAssertEqual(size.waistInches, [26])
        XCTAssertEqual(size.shoeEU, 38.5)
        XCTAssertEqual(size.shoeUK, 5.5)
    }

    func testKnownSizeDoesNotStackTheFitShift() {
        var profile = ShopperProfile.sample
        profile.knownTopSize = "S"
        profile.fit = .oversized
        let size = FitEngine.make(profile)
        XCTAssertEqual(size.letters.first, "S")
        XCTAssertEqual(size.letters, ["S", "M"])
    }

    func testOversizedAlsoKeepsTheRegularSize() {
        var profile = ShopperProfile.sample
        profile.fit = .oversized
        let size = FitEngine.make(profile)
        XCTAssertEqual(size.letters.first, "XL")
        XCTAssertTrue(size.letters.contains("M"))
    }

    func testEuropeanShoeConvertsToUS() {
        let shoes = FitEngine.shoeEquivalents(size: 42, system: .eu, fit: .mens)
        XCTAssertEqual(shoes.us, 9)
        XCTAssertEqual(shoes.uk, 8)
        XCTAssertEqual(shoes.cm, 27)
    }

    func testSizeLabels() {
        let size = FitEngine.make(.sample)
        XCTAssertTrue(SizeMatch.matches(label: "M", slot: .top, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "XL", slot: .top, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "32", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "36", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "9.0", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "8", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "42", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "ONE SIZE", slot: .accessory, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "中碼", slot: .top, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "Ｍ", slot: .top, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "大碼", slot: .top, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "270", slot: .shoes, size: size, shoeLabels: .cm))
        XCTAssertTrue(SizeMatch.matches(label: "２７", slot: .shoes, size: size, shoeLabels: .cm))
        XCTAssertFalse(SizeMatch.matches(label: "250", slot: .shoes, size: size, shoeLabels: .cm))
        XCTAssertTrue(SizeMatch.matches(label: "F", slot: .accessory, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "F", slot: .top, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "ONE SIZE", slot: .top, size: size, shoeLabels: .us))
        XCTAssertFalse(TitleGate.allows("Kids Oxford Shirt", spec: spec(.top)))
        XCTAssertTrue(SizeMatch.matches(label: "US 9 / UK 8 / EU 42", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "Women's 10.5", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "W10.5", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "27cm", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "Women's 9", slot: .shoes, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "43", slot: .shoes, size: size, shoeLabels: .eu))
        XCTAssertTrue(SizeMatch.matches(label: "M / 32", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "M / 36", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "32x30", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "32x28", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "30-32", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "Relaxed 30-32", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "34-36", slot: .bottom, size: size, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "32-30", slot: .bottom, size: size, shoeLabels: .us))
        var waist30 = ShopperProfile.sample
        waist30.knownWaistInch = 30
        let smallerWaist = FitEngine.make(waist30)
        XCTAssertTrue(SizeMatch.matches(label: "30-32", slot: .bottom, size: smallerWaist, shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "32-30", slot: .bottom, size: smallerWaist, shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "82x85", slot: .bottom, size: size, shoeLabels: .cm))
        XCTAssertFalse(SizeMatch.matches(label: "82x68", slot: .bottom, size: size, shoeLabels: .cm))
        XCTAssertTrue(SizeMatch.matches(label: "79-85", slot: .bottom, size: size, shoeLabels: .cm))
    }

    func testALabeledShoeDoesNotBorrowTheOtherScale() {
        var eight = ShopperProfile.sample
        eight.shoeSize = 8
        let smaller = FitEngine.make(eight)
        XCTAssertFalse(SizeMatch.matches(label: "US 9 / UK 8 / EU 42", slot: .shoes, size: smaller, shoeLabels: .us))
        var narrow = ShopperProfile.sample
        narrow.shoeSystem = .uk
        narrow.shoeFit = .mens
        narrow.shoeSize = 2
        let ukTwo = FitEngine.make(narrow)
        XCTAssertTrue(SizeMatch.matches(label: "2", slot: .shoes, size: ukTwo, shoeLabels: .uk))
        XCTAssertFalse(SizeMatch.matches(label: "9 2E", slot: .shoes, size: ukTwo, shoeLabels: .uk))
        XCTAssertFalse(SizeMatch.matches(label: "9 2A", slot: .shoes, size: ukTwo, shoeLabels: .uk))
        var ukFour = ShopperProfile.sample
        ukFour.shoeSystem = .uk
        ukFour.shoeFit = .mens
        ukFour.shoeSize = 4
        let ukFourSize = FitEngine.make(ukFour)
        XCTAssertFalse(SizeMatch.matches(label: "9 4E", slot: .shoes, size: ukFourSize, shoeLabels: .uk))
        XCTAssertFalse(SizeMatch.matches(label: "9/4E", slot: .shoes, size: ukFourSize, shoeLabels: .uk))
        XCTAssertTrue(SizeMatch.matches(label: "9 4E", slot: .shoes, size: FitEngine.make(.sample), shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "9/4E", slot: .shoes, size: FitEngine.make(.sample), shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "9D", slot: .shoes, size: FitEngine.make(.sample), shoeLabels: .us))
        var four = ShopperProfile.sample
        four.department = .womens
        four.shoeFit = .womens
        four.shoeSize = 4
        XCTAssertTrue(SizeMatch.matches(label: "4E", slot: .shoes, size: FitEngine.make(four), shoeLabels: .us))
        var euro = ShopperProfile.sample
        euro.department = .womens
        euro.shoeFit = .womens
        euro.shoeSystem = .eu
        euro.shoeSize = 38.5
        let eu = FitEngine.make(euro)
        XCTAssertTrue(SizeMatch.matches(label: "38.5", slot: .shoes, size: eu, shoeLabels: .eu))
        XCTAssertTrue(SizeMatch.matches(label: "39", slot: .shoes, size: eu, shoeLabels: .eu))
        XCTAssertTrue(SizeMatch.matches(label: "38", slot: .shoes, size: eu, shoeLabels: .eu))
        XCTAssertFalse(SizeMatch.matches(label: "37", slot: .shoes, size: eu, shoeLabels: .eu))
        XCTAssertTrue(SizeMatch.matches(label: "9EE", slot: .shoes, size: FitEngine.make(.sample), shoeLabels: .us))
        var half = ShopperProfile.sample
        half.shoeSize = 8.5
        XCTAssertTrue(SizeMatch.matches(label: "8.5EE", slot: .shoes, size: FitEngine.make(half), shoeLabels: .us))
        XCTAssertTrue(SizeMatch.matches(label: "8.5D", slot: .shoes, size: FitEngine.make(half), shoeLabels: .us))
        XCTAssertFalse(SizeMatch.matches(label: "8.5EE", slot: .shoes, size: FitEngine.make(.sample), shoeLabels: .us))
        var ten = ShopperProfile.sample
        ten.shoeSize = 10
        XCTAssertTrue(SizeMatch.matches(label: "10EEE", slot: .shoes, size: FitEngine.make(ten), shoeLabels: .us))
    }

    func testBothDepartmentsTreatEachSizeAsARealMatch() {
        var profile = ShopperProfile.sample
        profile.department = .all
        profile.heightCM = 170
        profile.weightKG = 65.4
        profile.fit = .regular
        let size = FitEngine.make(profile)
        XCTAssertEqual(SizeMatch.distance(label: "S", slot: .top, size: size, shoeLabels: .us), 0)
        XCTAssertEqual(SizeMatch.distance(label: "M", slot: .top, size: size, shoeLabels: .us), 0)
        let picks = Composer.compose(
            slotOffers: [.top: [
                sampleOffer(id: "women", title: "Oxford shirt", color: .navy, price: 40, sizeLabel: "M"),
                sampleOffer(id: "men", title: "Oxford shirt", color: .navy, price: 20, sizeLabel: "S"),
            ]],
            plan: plan(allowed: [.navy, .white], base: .navy),
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: [],
            size: size
        )
        XCTAssertEqual(picks.first?.chosen.id, "men")
    }

    func testTheWornSizeBeatsACheaperBackup() {
        var profile = ShopperProfile.sample
        profile.knownTopSize = "M"
        profile.fit = .oversized
        let size = FitEngine.make(profile)
        XCTAssertEqual(size.letters.first, "M")
        let offers = [
            sampleOffer(id: "large", title: "Oxford shirt", color: .navy, price: 15, sizeLabel: "L"),
            sampleOffer(id: "medium", title: "Oxford shirt", color: .navy, price: 40, sizeLabel: "M"),
        ]
        let picks = Composer.compose(
            slotOffers: [.top: offers],
            plan: plan(allowed: [.navy, .white], base: .navy),
            objective: .lowestPrice,
            currency: "USD",
            budget: 30,
            excluding: [],
            size: size
        )
        XCTAssertEqual(picks.first?.chosen.id, "medium")
    }

    func testColors() {
        XCTAssertEqual(ColorFamily.detect("OFF WHITE"), .white)
        XCTAssertEqual(ColorFamily.detect("NATURAL WHITE"), .white)
        XCTAssertEqual(ColorFamily.detect("NAVY"), .navy)
        XCTAssertEqual(ColorFamily.detect("DARK GRAY"), .gray)
        XCTAssertNil(ColorFamily.detect(""))
    }

    func testHotWorkoutSkipsTheCoat() {
        var profile = ShopperProfile.sample
        profile.climate = .hot
        profile.styles = [.athletic]
        let plan = StyleEngine.plan(profile: profile, occasion: .workout, seed: 0)
        XCTAssertFalse(plan.slots.contains { $0.slot == .outerwear })
        XCTAssertTrue(plan.slots.contains { $0.slot == .top })
        XCTAssertTrue(plan.slots.contains { $0.slot == .shoes })
    }

    func testKoreaWonStaysBuyable() {
        var coat = sampleOffer(id: "coat", title: "Wool coat", slot: .outerwear, color: .navy, price: 149_000)
        coat.currency = "KRW"
        XCTAssertTrue(StockGate.buyable(coat))
        coat.price = 2_000_000
        XCTAssertFalse(StockGate.buyable(coat))
        let dollars = sampleOffer(id: "coat", title: "Wool coat", slot: .outerwear, color: .navy, price: 149_000)
        XCTAssertFalse(StockGate.buyable(dollars))
    }

    func testBothKeepsTheShoeScale() {
        XCTAssertEqual(Department.womens.shoeFit(keeping: .mens), .womens)
        XCTAssertEqual(Department.mens.shoeFit(keeping: .womens), .mens)
        XCTAssertEqual(Department.all.shoeFit(keeping: .womens), .womens)
    }

    func testWorkUpgradesStreet() {
        var profile = ShopperProfile.sample
        profile.styles = [.street]
        profile.climate = .mild
        let plan = StyleEngine.plan(profile: profile, occasion: .work, seed: 0)
        let top = plan.slots.first { $0.slot == .top }
        XCTAssertEqual(top?.queries.first, "oxford shirt")
    }

    func testDateForWomensUsesADressAndAFallback() {
        var profile = ShopperProfile.sample
        profile.department = .womens
        profile.styles = [.classic]
        let plan = StyleEngine.plan(profile: profile, occasion: .date, seed: 0)
        XCTAssertTrue(plan.slots.contains { $0.slot == .dress })
        XCTAssertFalse(plan.slots.contains { $0.slot == .top })
        XCTAssertTrue(plan.fallbackSlots.contains { $0.slot == .top })
    }

    func testLowestPriceSkipsTheAvoidedColor() {
        let plan = plan(allowed: [.navy, .white], base: .navy)
        let offers = [
            sampleOffer(id: "red", title: "Oxford shirt", color: .red, price: 10),
            sampleOffer(id: "navy", title: "Oxford shirt", color: .navy, price: 40),
        ]
        let picks = Composer.compose(
            slotOffers: [.top: offers],
            plan: plan,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first?.chosen.id, "navy")
    }

    func testInStockPieceStaysWhenItsColorIsOutsideThePalette() {
        let plan = plan(allowed: [.navy, .white], base: .navy)
        let picks = Composer.compose(
            slotOffers: [.top: [sampleOffer(id: "red", title: "Oxford shirt", color: .red, price: 30)]],
            plan: plan,
            objective: .bestMatch,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first?.chosen.id, "red")
    }

    func testShoeSizeFollowsTheShop() {
        XCTAssertEqual(FitEngine.size(in: .cm, size: 9, from: .us, fit: .mens), 27)
        XCTAssertEqual(FitEngine.size(in: .uk, size: 27, from: .cm, fit: .mens), 8)
        XCTAssertEqual(FitEngine.size(in: .us, size: 9, from: .us, fit: .mens), 9)
        XCTAssertEqual(FitEngine.size(in: .uk, size: 6, from: .us, fit: .womens), 3.5)
        XCTAssertTrue(ShoeSystem.uk.range.contains(3.5))
        XCTAssertEqual(FitEngine.size(in: .cm, size: 15, from: .us, fit: .mens), 33)
        XCTAssertTrue(ShoeSystem.cm.range.contains(33))
        XCTAssertTrue(ShoeSystem.cm.range(for: .mens).contains(FitEngine.size(in: .cm, size: 9, from: .us, fit: .mens)))
        XCTAssertEqual(FitEngine.size(in: .us, size: 1.5, from: .uk, fit: .womens), 4)
        XCTAssertEqual(FitEngine.size(in: .us, size: 9, from: .us, fit: .womens, fromFit: .mens), 10.5)
        XCTAssertEqual(FitEngine.size(in: .us, size: 10.5, from: .us, fit: .mens, fromFit: .womens), 9)
        XCTAssertTrue(ShoeSystem.us.range(for: .womens).contains(4))
        var small = ShopperProfile.sample
        small.department = .womens
        small.shoeFit = .womens
        small.shoeSystem = .uk
        small.shoeSize = 1.5
        XCTAssertTrue(SizeMatch.matches(label: "1.5", slot: .shoes, size: FitEngine.make(small), shoeLabels: .uk))
        var large = ShopperProfile.sample
        large.shoeSystem = .cm
        large.shoeSize = 34
        let largeSize = FitEngine.make(large)
        XCTAssertTrue(SizeMatch.matches(label: "34", slot: .shoes, size: largeSize, shoeLabels: .cm))
        XCTAssertTrue(SizeMatch.matches(label: "340", slot: .shoes, size: largeSize, shoeLabels: .cm))
        var euro = ShopperProfile.sample
        euro.department = .womens
        euro.shoeFit = .womens
        euro.shoeSystem = .eu
        euro.shoeSize = 34.5
        XCTAssertTrue(SizeMatch.matches(label: "34.5", slot: .shoes, size: FitEngine.make(euro), shoeLabels: .cm))
    }

    func testBestMatchRepairsDownToTheBudget() {
        let plan = plan(allowed: [.navy, .white], base: .navy)
        let offers = [
            sampleOffer(id: "fancy", title: "Oxford shirt", color: .navy, price: 80),
            sampleOffer(id: "plain", title: "Shirt", color: .navy, price: 25),
        ]
        let picks = Composer.compose(
            slotOffers: [.top: offers],
            plan: plan,
            objective: .bestMatch,
            currency: "USD",
            budget: 50,
            excluding: []
        )
        XCTAssertEqual(picks.first?.chosen.id, "plain")
        XCTAssertEqual(picks.first?.alternates.first?.id, "fancy")
    }

    func testBudgetRepairKeepsSwappingUntilTheOutfitFits() {
        var look = plan(allowed: [.navy, .black, .white], base: .navy)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [
                    sampleOffer(id: "fancy-shirt", title: "Oxford shirt", color: .navy, price: 90),
                    sampleOffer(id: "plain-shirt", title: "Shirt", color: .navy, price: 40),
                ],
                .shoes: [
                    sampleOffer(id: "fancy-shoes", title: "Leather shoes", slot: .shoes, color: .black, price: 80),
                    sampleOffer(id: "plain-shoes", title: "Shoes", slot: .shoes, color: .black, price: 20),
                ],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 70,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .top }?.chosen.id, "plain-shirt")
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.id, "plain-shoes")
        XCTAssertLessThanOrEqual(picks.reduce(0) { $0 + $1.chosen.price }, 70)
    }

    func testBudgetRepairDropsTheExtraBeforeARequiredPiece() {
        var look = plan(allowed: [.navy, .black], base: .navy)
        look.slots = [spec(.top), spec(.shoes), spec(.accessory)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 60)],
                .shoes: [sampleOffer(id: "shoes", title: "Leather shoes", slot: .shoes, color: .black, price: 50)],
                .accessory: [sampleOffer(id: "belt", title: "Leather belt", slot: .accessory, color: .black, price: 40)],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 120,
            excluding: []
        )
        XCTAssertEqual(Set(picks.map(\.slot)), [.top, .shoes])
        XCTAssertEqual(picks.reduce(0) { $0 + $1.chosen.price }, 110)
    }

    func testOneProductIsNotWornTwice() {
        var look = plan(allowed: [.navy, .black], base: .navy)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [sampleOffer(id: "shirt", productID: "same", title: "Oxford shirt", color: .navy, price: 30)],
                .shoes: [
                    sampleOffer(id: "same-shoe", productID: "same", title: "Leather shoes", slot: .shoes, color: .black, price: 40),
                    sampleOffer(id: "other-shoe", productID: "other", title: "Leather shoes", slot: .shoes, color: .black, price: 45),
                ],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .top }?.chosen.productID, "same")
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.productID, "other")
    }

    func testATakenPalettePieceFallsBackToAnotherColor() {
        var look = plan(allowed: [.navy, .black, .pink], base: .navy, accent: .pink)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [sampleOffer(id: "navy-shirt", productID: "shared", title: "Oxford shirt", color: .navy, price: 30)],
                .shoes: [
                    sampleOffer(id: "black-shoes", productID: "shared", title: "Leather shoes", slot: .shoes, color: .black, price: 40),
                    sampleOffer(id: "pink-shoes", productID: "other", title: "Leather shoes", slot: .shoes, color: .pink, price: 42),
                ],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.id, "pink-shoes")
    }

    func testRequiredTopKeepsTheOnlyShirt() {
        var look = plan(allowed: [.navy], base: .navy)
        look.slots = [
            SlotSpec(slot: .outerwear, title: "Layer", queries: ["overshirt"], include: ["shirt"], exclude: StyleEngine.excludes(for: .outerwear), required: false),
            SlotSpec(slot: .top, title: "Top", queries: ["oxford shirt"], include: ["shirt"], exclude: StyleEngine.excludes(for: .top), required: true),
        ]
        let picks = Composer.compose(
            slotOffers: [
                .outerwear: [sampleOffer(id: "layer", productID: "only", title: "Oxford shirt", slot: .outerwear, color: .navy, price: 40)],
                .top: [sampleOffer(id: "shirt", productID: "only", title: "Oxford shirt", color: .navy, price: 30)],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .top }?.chosen.productID, "only")
        XCTAssertNil(picks.first { $0.slot == .outerwear })
    }

    func testSwapDoesNotReuseAPieceAlreadyWorn() {
        var look = plan(allowed: [.navy, .black], base: .navy)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [
                    sampleOffer(id: "shirt-a", productID: "A", title: "Oxford shirt", color: .navy, price: 20),
                    sampleOffer(id: "shirt-b", productID: "B", title: "Oxford shirt", color: .navy, price: 30),
                ],
                .shoes: [
                    sampleOffer(id: "shoe-b", productID: "B", title: "Leather shoes", slot: .shoes, color: .black, price: 40),
                    sampleOffer(id: "shoe-c", productID: "C", title: "Leather shoes", slot: .shoes, color: .black, price: 50),
                ],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.productID, "B")
        XCTAssertTrue(picks.first { $0.slot == .top }?.alternates.contains { $0.id == "shirt-b" } ?? false)
        let bundle = OutfitBundle(
            id: UUID(),
            occasion: .everyday,
            objective: .lowestPrice,
            pieces: picks,
            currency: "USD",
            total: 60,
            compareAtTotal: 60,
            savings: 0,
            budget: 200,
            overBudget: false,
            summary: "Classic",
            fitNotes: [],
            notice: nil,
            missing: [],
            sourceLine: "In stock at Uniqlo.",
            compareLinks: [],
            marketName: "United States",
            shoppedMarketID: "us",
            createdAt: Date()
        )
        XCTAssertEqual(bundle.replacing(offerID: "shirt-b", in: .top).id, bundle.id)
        let freed = bundle.replacing(offerID: "shoe-c", in: .shoes)
        XCTAssertEqual(freed.pieces.first { $0.slot == .shoes }?.chosen.productID, "C")
        let worn = freed.replacing(offerID: "shirt-b", in: .top)
        XCTAssertEqual(worn.pieces.first { $0.slot == .top }?.chosen.productID, "B")
        XCTAssertEqual(worn.pieces.first { $0.slot == .shoes }?.chosen.productID, "C")
    }

    func testAReleasedPieceReturnsToTheOtherSlot() {
        var look = plan(allowed: [.navy, .black], base: .navy)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [
                    sampleOffer(id: "shirt-a", productID: "A", title: "Oxford shirt", color: .navy, price: 20),
                    sampleOffer(id: "shirt-d", productID: "D", title: "Oxford shirt", color: .navy, price: 25),
                ],
                .shoes: [
                    sampleOffer(id: "shoe-a", productID: "A", title: "Leather shoes", slot: .shoes, color: .black, price: 40),
                    sampleOffer(id: "shoe-c", productID: "C", title: "Leather shoes", slot: .shoes, color: .black, price: 50),
                ],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .top }?.chosen.productID, "A")
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.productID, "C")
        XCTAssertTrue(picks.first { $0.slot == .shoes }?.alternates.contains { $0.id == "shoe-a" } ?? false)
        let bundle = OutfitBundle(
            id: UUID(),
            occasion: .everyday,
            objective: .lowestPrice,
            pieces: picks,
            currency: "USD",
            total: 70,
            compareAtTotal: 70,
            savings: 0,
            budget: 200,
            overBudget: false,
            summary: "Classic",
            fitNotes: [],
            notice: nil,
            missing: [],
            sourceLine: "In stock at Uniqlo.",
            compareLinks: [],
            marketName: "United States",
            shoppedMarketID: "us",
            createdAt: Date()
        )
        XCTAssertEqual(bundle.replacing(offerID: "shoe-a", in: .shoes).id, bundle.id)
        let moved = bundle.replacing(offerID: "shirt-d", in: .top)
        XCTAssertEqual(moved.replacing(offerID: "shoe-a", in: .shoes).pieces.first { $0.slot == .shoes }?.chosen.id, "shoe-a")
    }

    func testAHeldSwapKeepsTheColorTheSlotAllows() {
        var look = plan(allowed: [.navy, .black, .pink], base: .navy, accent: .pink)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [
                    sampleOffer(id: "fancy-shirt", productID: "A", title: "Oxford shirt", color: .navy, price: 90),
                    sampleOffer(id: "plain-shirt", productID: "D", title: "Shirt", color: .navy, price: 20),
                ],
                .shoes: [
                    sampleOffer(id: "shoe-a-pink", productID: "A", title: "Leather shoes", slot: .shoes, color: .pink, price: 15),
                    sampleOffer(id: "shoe-a-black", productID: "A", title: "Leather shoes", slot: .shoes, color: .black, price: 30),
                    sampleOffer(id: "shoe-c", productID: "C", title: "Leather shoes", slot: .shoes, color: .black, price: 80),
                ],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 50,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .top }?.chosen.id, "plain-shirt")
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.id, "shoe-a-black")
        XCTAssertFalse(picks.first { $0.slot == .shoes }?.alternates.contains { $0.id == "shoe-a-pink" } ?? true)
    }

    func testACompleteOutfitIsShownBeforeAPartialOne() {
        let shirt = SlotPick(slot: .top, chosen: sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 30), alternates: [])
        let pants = SlotPick(slot: .bottom, chosen: sampleOffer(id: "pants", title: "Chino pants", slot: .bottom, color: .navy, price: 30), alternates: [])
        let shoes = SlotPick(slot: .shoes, chosen: sampleOffer(id: "shoes", title: "Leather shoes", slot: .shoes, color: .black, price: 40), alternates: [])
        let ordered = Composer.preferComplete([[shirt], [shirt, pants, shoes]], dressRequested: false)
        XCTAssertEqual(ordered.first?.map(\.slot), [.top, .bottom, .shoes])
        XCTAssertEqual(ordered.count, 2)
    }

    func testShoesPreferANeutralOverTheAccent() {
        var look = plan(allowed: [.navy, .pink, .black, .white], base: .navy, accent: .pink)
        look.slots = [spec(.top), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [sampleOffer(id: "shirt", title: "Oxford shirt", slot: .top, color: .navy, price: 30)],
                .shoes: [
                    sampleOffer(id: "pink", title: "Leather shoes", slot: .shoes, color: .pink, price: 40),
                    sampleOffer(id: "black", title: "Leather shoes", slot: .shoes, color: .black, price: 45),
                ],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.id, "black")
    }

    func testSalePriceAndStockParsing() throws {
        let offers = try FastRetailingParser.offers(
            detail: Data(detailJSON.utf8),
            stock: Data(stockJSON.utf8),
            store: store,
            slot: .top,
            size: FitEngine.make(.sample),
            shoeLabels: .us,
            department: .mens,
            rating: 4.5,
            productID: "E1-000",
            fallbackName: "Oxford Shirt"
        )
        XCTAssertEqual(offers.count, 2)
        let navy = try XCTUnwrap(offers.first { $0.colorFamily == .navy })
        XCTAssertEqual(navy.price, 20)
        XCTAssertEqual(navy.compareAt, 40)
        XCTAssertEqual(navy.discountPercent, 50)
        XCTAssertTrue(navy.productURL.absoluteString.contains("colorDisplayCode=69"))
        XCTAssertTrue(navy.productURL.absoluteString.contains("sizeDisplayCode=004"))
        XCTAssertFalse(offers.contains { $0.sizeLabel == "XL" })
        XCTAssertTrue(FastRetailingParser.accepts(gender: "WOMENS", department: .womens))
        XCTAssertFalse(FastRetailingParser.accepts(gender: "WOMENS", department: .mens))
        XCTAssertTrue(FastRetailingParser.accepts(gender: "MALE", department: .mens))
        XCTAssertFalse(FastRetailingParser.accepts(gender: "MALE", department: .womens))
        XCTAssertTrue(FastRetailingParser.accepts(gender: "UNISEX", department: .womens))
        let counted = try FastRetailingParser.offers(
            detail: Data(countedDetailJSON.utf8),
            stock: Data(countedStockJSON.utf8),
            store: store,
            slot: .top,
            size: FitEngine.make(.sample),
            shoeLabels: .us,
            department: .mens,
            rating: nil,
            productID: "E2",
            fallbackName: "Oxford Shirt"
        )
        XCTAssertEqual(counted.count, 1)
        XCTAssertEqual(counted[0].colorName, "WHITE")
        XCTAssertTrue(counted[0].lowStock)
    }

    func testShopifyKeepsTheInStockSize() throws {
        let offers = try ShopifyParser.offers(
            from: Data(shopifyJSON.utf8),
            domain: "www.allbirds.com",
            fallbackBrand: "Allbirds",
            slot: .shoes,
            size: FitEngine.make(.sample)
        )
        XCTAssertEqual(offers.count, 1)
        XCTAssertEqual(offers[0].sizeLabel, "9")
        XCTAssertEqual(offers[0].price, 98)
        XCTAssertEqual(offers[0].currency, "USD")
        XCTAssertEqual(offers[0].productURL.host, "www.allbirds.com")
    }

    func testOutfitsDoNotCarrySearchLinks() {
        let market = Markets.market(id: "hk")
        XCTAssertEqual(market.fallbackID, "sg")
        XCTAssertTrue(Markets.compareLinks(for: market, phrase: "oxford shirt").isEmpty)
    }

    func testShopifyPageKeepsOnlyTheAvailableSize() {
        let offers = ShopifyParser.confirmed(
            from: Data(shopifyProductJS.utf8),
            domain: "www.allbirds.com",
            fallbackBrand: "Allbirds",
            slot: .shoes,
            size: FitEngine.make(.sample)
        )
        XCTAssertEqual(offers.count, 1)
        XCTAssertEqual(offers[0].sizeLabel, "9")
        XCTAssertEqual(offers[0].price, 98)
        XCTAssertEqual(offers[0].productURL.absoluteString, "https://www.allbirds.com/products/mens-wool-runner?variant=2")
        XCTAssertTrue(StockGate.buyable(offers[0]))
        let backorder = ShopifyParser.confirmed(
            from: Data(shopifyBackorderJS.utf8),
            domain: "www.allbirds.com",
            fallbackBrand: "Allbirds",
            slot: .shoes,
            size: FitEngine.make(.sample)
        )
        XCTAssertEqual(backorder.count, 1)
        XCTAssertTrue(backorder[0].productURL.absoluteString.contains("variant=2"))
        XCTAssertTrue(backorder[0].lowStock)
        XCTAssertFalse(TitleGate.allows("Oxford shirt pre-order", spec: spec(.top)))
    }

    func testDressShoesAndBeltedCoatsStayInTheSearch() {
        XCTAssertTrue(TitleGate.allows("Men's Dress Shoes", spec: spec(.shoes)))
        XCTAssertTrue(TitleGate.allows("Leather Dress Oxfords", spec: spec(.shoes)))
        XCTAssertFalse(TitleGate.allows("Oxford Dress", spec: spec(.shoes)))
        XCTAssertFalse(TitleGate.allows("Summer Dresses", spec: spec(.shoes)))
        XCTAssertTrue(TitleGate.allows("Belted Wool Coat", spec: spec(.outerwear)))
        XCTAssertTrue(TitleGate.allows("Belted Midi Dress", spec: spec(.dress)))
        XCTAssertFalse(TitleGate.allows("Leather Belt", spec: spec(.outerwear)))
        XCTAssertFalse(TitleGate.allows("Men's Sweatpants", spec: spec(.top)))
        XCTAssertFalse(TitleGate.allows("Sweatshirt", spec: spec(.bottom)))
        XCTAssertFalse(TitleGate.allows("Cotton Overshirt", spec: spec(.shoes)))
        XCTAssertFalse(TitleGate.allows("Tshirt", spec: spec(.bottom)))
        XCTAssertFalse(TitleGate.allows("Kids Oxford Shirt", spec: spec(.top)))
    }

    func testMissingDressChoosesClothesBeforeShoes() {
        var look = plan(allowed: [.navy, .pink, .black, .white], base: .navy, accent: .pink)
        look.slots = [spec(.shoes), spec(.dress)]
        look.fallbackSlots = [spec(.top)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [sampleOffer(id: "shirt", title: "Oxford shirt", slot: .top, color: .pink, price: 30)],
                .shoes: [
                    sampleOffer(id: "pink", title: "Leather shoes", slot: .shoes, color: .pink, price: 40),
                    sampleOffer(id: "black", title: "Leather shoes", slot: .shoes, color: .black, price: 40),
                ],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first { $0.slot == .top }?.chosen.id, "shirt")
        XCTAssertEqual(picks.first { $0.slot == .shoes }?.chosen.id, "pink")
    }

    func testHongKongFallbackSaysThePricesAreSingapore() {
        let note = Markets.fallbackNotice(asked: Markets.market(id: "hk"), shopped: Markets.market(id: "sg"))
        XCTAssertEqual(note, "Hong Kong didn't answer, so these prices are Singapore (SGD).")
        XCTAssertNil(Markets.fallbackNotice(asked: Markets.market(id: "us"), shopped: Markets.market(id: "us")))
    }

    func testBothDepartmentsKeepTheirOwnWaist() {
        var profile = ShopperProfile.sample
        profile.department = .all
        profile.fit = .oversized
        let size = FitEngine.make(profile)
        XCTAssertEqual(size.waistInches, [33, 36])
        XCTAssertTrue(size.summary.contains("33"))
        XCTAssertTrue(size.summary.contains("36"))
    }

    func testDressFallsBackToSeparatesWhenNoneAreInStock() {
        var look = plan(allowed: [.navy, .white, .black], base: .navy)
        look.slots = [spec(.dress), spec(.shoes)]
        look.fallbackSlots = [spec(.top), spec(.bottom), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .top: [sampleOffer(id: "shirt", title: "Oxford shirt", slot: .top, color: .navy, price: 30)],
                .bottom: [sampleOffer(id: "chino", title: "Chino pants", slot: .bottom, color: .navy, price: 40)],
                .shoes: [sampleOffer(id: "shoe", title: "Leather shoes", slot: .shoes, color: .black, price: 50)],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertTrue(picks.contains { $0.slot == .top })
        XCTAssertTrue(picks.contains { $0.slot == .bottom })
        XCTAssertFalse(picks.contains { $0.slot == .dress })
    }

    func testDressStaysWhenOneIsInStock() {
        var look = plan(allowed: [.navy, .black], base: .navy)
        look.slots = [spec(.dress), spec(.shoes)]
        look.fallbackSlots = [spec(.top), spec(.bottom), spec(.shoes)]
        let picks = Composer.compose(
            slotOffers: [
                .dress: [sampleOffer(id: "dress", title: "Wool dress", slot: .dress, color: .navy, price: 60)],
                .top: [sampleOffer(id: "shirt", title: "Oxford shirt", slot: .top, color: .navy, price: 30)],
                .shoes: [sampleOffer(id: "shoe", title: "Leather shoes", slot: .shoes, color: .black, price: 50)],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 300,
            excluding: []
        )
        XCTAssertTrue(picks.contains { $0.slot == .dress })
        XCTAssertFalse(picks.contains { $0.slot == .top })
    }

    func testHongKongHuntUsesTheSingaporeFallbackOnlyWhenSilent() {
        let hongKong = Markets.market(id: "hk")
        XCTAssertEqual(Markets.alternateWhenSilent(hongKong, reached: false, foundSomething: false)?.id, "sg")
        XCTAssertNil(Markets.alternateWhenSilent(hongKong, reached: true, foundSomething: false))
        XCTAssertNil(Markets.alternateWhenSilent(Markets.market(id: "us"), reached: false, foundSomething: false))
    }

    func testCustomBudgetMovesOntoTheNewMarketScale() {
        XCTAssertEqual(Markets.convertedBudget(160, from: "us", to: "jp"), 15000)
        XCTAssertEqual(Markets.convertedBudget(80, from: "us", to: "sg"), 90)
        XCTAssertEqual(Markets.convertedBudget(1800, from: "hk", to: "sg"), 360)
        XCTAssertEqual(Markets.convertedBudget(5000, from: "us", to: "jp"), 80000)
    }

    func testSwapRecalculatesTheTotal() {
        let bundle = OutfitBundle(
            id: UUID(),
            occasion: .work,
            objective: .bestMatch,
            pieces: [SlotPick(
                slot: .top,
                chosen: sampleOffer(id: "a", title: "Oxford shirt", color: .navy, price: 40),
                alternates: [sampleOffer(id: "b", title: "Oxford shirt", color: .white, price: 25)]
            )],
            currency: "USD",
            total: 40,
            compareAtTotal: 40,
            savings: 0,
            budget: 100,
            overBudget: false,
            summary: "Classic",
            fitNotes: [],
            notice: nil,
            missing: [],
            sourceLine: "In stock at Uniqlo.",
            compareLinks: [],
            marketName: "United States",
            shoppedMarketID: "us",
            createdAt: Date()
        )
        let swapped = bundle.replacing(offerID: "b", in: .top)
        XCTAssertNotEqual(swapped.id, bundle.id)
        XCTAssertEqual(swapped.total, 25)
        XCTAssertEqual(swapped.pieces[0].chosen.id, "b")
        XCTAssertEqual(swapped.pieces[0].alternates.first?.id, "a")
        XCTAssertEqual(swapped.sourceLine, "In stock at Uniqlo.")
        var broken = ShopperProfile.sample
        broken.heightCM = 300
        broken.weightKG = .nan
        broken.budget = .nan
        broken.shoeSize = 10_000
        broken.marketID = "nope"
        let clean = broken.sanitized()
        XCTAssertEqual(clean.heightCM, 210)
        XCTAssertEqual(clean.weightKG, 65)
        XCTAssertEqual(clean.marketID, "sg")
        XCTAssertEqual(clean.budget, Markets.market(id: "sg").defaultBudget)
        XCTAssertLessThanOrEqual(clean.shoeSize, clean.shoeSystem.range.upperBound)
    }

    func testMoneyUsesTheCountrySymbol() {
        XCTAssertEqual(Format.money(900, "HKD"), "HK$900")
        XCTAssertEqual(Format.money(180, "SGD"), "S$180")
        XCTAssertEqual(Format.money(15000, "JPY"), "¥15,000")
        XCTAssertEqual(Format.money(16, "USD"), "US$16")
        XCTAssertEqual(Format.money(.nan, "HKD"), "HK$—")
        XCTAssertEqual(Format.sizeNumber(9), "9")
        XCTAssertEqual(Format.sizeNumber(9.5), "9.5")
        XCTAssertEqual(Format.sizeNumber(.nan), "—")
        XCTAssertFalse(Format.sizeNumber(1e20).isEmpty)
        XCTAssertNil(WebLink.page(URL(string: "http://www.uniqlo.com/us")!))
        if let script = URL(string: "javascript:alert(1)") {
            XCTAssertNil(WebLink.page(script))
        }
        XCTAssertEqual(WebLink.page(URL(string: "https://www.uniqlo.com/us")!)?.host, "www.uniqlo.com")
        XCTAssertNil(WebLink.image("http://cdn.example/a.jpg"))
        XCTAssertEqual(WebLink.image("https://cdn.example/a.jpg")?.scheme, "https")
    }

    func testMissingLanguageFollowsThePhone() {
        XCTAssertEqual(Speech.language(matching: "zh-HK"), "zh-Hant")
        XCTAssertEqual(Speech.language(matching: "zh-Hant-HK"), "zh-Hant")
        XCTAssertEqual(Speech.language(matching: "zh-Hans-CN"), "zh-Hans")
        XCTAssertEqual(Speech.language(matching: "zh"), "zh-Hant")
        XCTAssertEqual(Speech.language(matching: "ja-JP"), "ja")
        XCTAssertEqual(Speech.language(matching: "en-US"), "en")
        var profile = ShopperProfile.sample
        profile.languageCode = nil
        XCTAssertEqual(profile.appLanguage, Speech.phoneLanguage())
        profile.languageCode = "zh-Hant"
        XCTAssertEqual(profile.hongKongCatalogLanguage, "zh_HK")
    }

    func testHongKongSearchWordsAreTraditionalChinese() {
        XCTAssertEqual(Queries.localized("oxford shirt", language: "zh-Hant"), "牛津襯衫")
        XCTAssertEqual(Queries.localized("jeans", language: "zh_HK"), "牛仔褲")
        XCTAssertEqual(ColorFamily.detect("09 黑色"), .black)
        XCTAssertEqual(ColorFamily.detect("60 淺藍色"), .blue)
        XCTAssertEqual(ColorFamily.detect("粉紅色"), .pink)
        XCTAssertEqual(ColorFamily.detect("粉红"), .pink)
        XCTAssertEqual(ColorFamily.detect("紅色"), .red)
        XCTAssertEqual(Markets.displayName(Markets.market(id: "hk"), language: "zh-Hant"), "香港")
    }

    func testHongKongCatalogKeepsTheInStockSize() {
        let listings = HongKongParser.listings(from: Data(hongKongSearchJSON.utf8))
        XCTAssertEqual(listings.count, 1)
        XCTAssertEqual(listings[0].productCode, "u0000000055637")
        XCTAssertEqual(listings[0].price, 149)
        let offers = HongKongParser.offers(
            detail: Data(hongKongDetailJSON.utf8),
            product: listings[0],
            language: "zh_HK",
            slot: .top,
            size: FitEngine.make(.sample),
            shoeLabels: .cm,
            department: .mens
        )
        XCTAssertEqual(offers.count, 1)
        XCTAssertEqual(offers[0].sizeLabel, "M")
        XCTAssertEqual(offers[0].currency, "HKD")
        XCTAssertEqual(offers[0].price, 149)
        XCTAssertEqual(offers[0].colorFamily, .black)
        XCTAssertTrue(HongKongParser.accepts(sex: "男女裝", english: "UNISEX", department: .mens))
        XCTAssertTrue(HongKongParser.accepts(sex: "男女裝", english: "UNISEX", department: .womens))
        XCTAssertTrue(HongKongParser.accepts(sex: "UNISEX", english: "UNISEX", gender: "男裝 Men", department: .mens))
        XCTAssertFalse(HongKongParser.accepts(sex: "UNISEX", english: "UNISEX", gender: "男裝 Men", department: .womens))
        XCTAssertTrue(HongKongParser.accepts(sex: "男裝", english: "MEN", department: .mens))
        XCTAssertFalse(HongKongParser.accepts(sex: "女裝", english: "WOMEN", department: .mens))
        XCTAssertTrue(HongKongParser.accepts(sex: "女裝", english: "WOMEN", department: .womens))
        XCTAssertTrue(offers[0].productURL.absoluteString.contains("pid=u0000000055637"))
        XCTAssertTrue(offers[0].productURL.scheme == "https")
        XCTAssertFalse(HongKongParser.accepts(sex: "男孩", english: "BOY", department: .mens))
        XCTAssertFalse(HongKongParser.accepts(sex: "男孩", english: "", department: .all))
        XCTAssertFalse(TitleGate.allows("男孩 T恤", spec: spec(.top)))
        let numbered = HongKongParser.listings(from: Data(#"{"success":true,"resp":[{"productList":[{"productCode":55637,"name":"牛津襯衫","minPrice":149,"stock":"Y"}]}]}"#.utf8))
        XCTAssertEqual(numbered.first?.productCode, "55637")
        let soldOut = HongKongParser.listings(from: Data(#"{"success":true,"resp":[{"productList":[{"productCode":"1","name":"牛津襯衫","minPrice":149,"stock":"n"}]}]}"#.utf8))
        XCTAssertEqual(soldOut.first?.inStock, false)
        let flagged = HongKongParser.offers(
            detail: Data(hongKongFlagJSON.utf8),
            product: listings[0],
            language: "zh_HK",
            slot: .top,
            size: FitEngine.make(.sample),
            shoeLabels: .cm,
            department: .mens
        )
        XCTAssertEqual(flagged.map(\.colorName), ["黑色"])
        XCTAssertFalse(flagged[0].lowStock)
        let skippedNull = HongKongParser.offers(
            detail: Data(hongKongNullJSON.utf8),
            product: listings[0],
            language: "zh_HK",
            slot: .top,
            size: FitEngine.make(.sample),
            shoeLabels: .cm,
            department: .mens
        )
        XCTAssertEqual(Set(skippedNull.map(\.colorName)), Set(["白色", "黑色"]))
    }

    func testSeveralSetsUseDifferentProducts() {
        let look = plan(allowed: [.navy, .white, .black], base: .navy)
        let sets = Composer.composeMany(
            slotOffers: [
                .top: [
                    sampleOffer(id: "a", title: "Oxford shirt", color: .navy, price: 40),
                    sampleOffer(id: "b", title: "Oxford shirt", color: .white, price: 30),
                    sampleOffer(id: "c", title: "Oxford shirt", color: .black, price: 25),
                ],
            ],
            plan: look,
            objective: .bestMatch,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertGreaterThanOrEqual(sets.count, 2)
        XCTAssertNotEqual(sets[0][0].chosen.id, sets[1][0].chosen.id)
        let many = (0..<6).map { sampleOffer(id: "p\($0)", title: "Oxford shirt", color: .navy, price: Double(10 + $0)) }
        let six = Composer.composeMany(
            slotOffers: [.top: many],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: [],
            limit: 6
        )
        XCTAssertEqual(six.count, 6)
        XCTAssertEqual(Set(six.map { $0[0].chosen.id }).count, 6)
        XCTAssertFalse(TitleGate.allows("牛仔褲", spec: spec(.top)))
        XCTAssertTrue(TitleGate.allows("牛津襯衫", spec: spec(.top)))
        let pants = SlotSpec(slot: .bottom, title: "Pants", queries: [], include: ["pant", "褲"], exclude: StyleEngine.excludes(for: .bottom), required: true)
        XCTAssertFalse(TitleGate.allows("牛津襯衫", spec: pants))
        XCTAssertTrue(TitleGate.allows("斜紋褲", spec: pants))
        XCTAssertEqual(
            TitleGate.preferred(["Oxford shirt", "Linen shirt", "Polo shirt", "Mystery item"], spec: spec(.top), minimum: 3) { $0 },
            ["Oxford shirt", "Linen shirt", "Polo shirt"]
        )
        XCTAssertEqual(
            TitleGate.preferred(["Oxford shirt", "Mystery item"], spec: spec(.top), minimum: 3) { $0 }.count,
            2
        )
    }

    func testOrdinaryCatalogTitlesStayInTheSlot() {
        let plan = StyleEngine.plan(profile: .sample, occasion: .everyday, seed: 0)
        func piece(_ slot: GarmentSlot) -> SlotSpec {
            plan.slots.first { $0.slot == slot } ?? spec(slot)
        }
        let bottoms = piece(.bottom)
        let kept = TitleGate.preferred(
            ["Pleated pants", "Jeans", "Chino pants", "チノパン", "ワイドフィットチノ"],
            spec: bottoms,
            minimum: 3
        ) { $0 }
        XCTAssertTrue(kept.contains("チノパン"))
        XCTAssertTrue(kept.contains("ワイドフィットチノ"))
        XCTAssertTrue(TitleGate.names("Merino Jumper", spec: piece(.top)))
        XCTAssertTrue(TitleGate.allows("Dress shirt", spec: piece(.top)))
        XCTAssertTrue(TitleGate.allows("Dress Oxford Shirt", spec: piece(.top)))
        XCTAssertTrue(TitleGate.allows("Dress Polo Shirt", spec: piece(.top)))
        XCTAssertTrue(TitleGate.allows("Dress Button-Down", spec: piece(.top)))
        XCTAssertTrue(TitleGate.allows("Dress T-Shirt", spec: piece(.top)))
        XCTAssertTrue(TitleGate.allows("Dress Shirt with Spread Collar", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("Jumper Dress", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("Shirt Dress", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("Midi Dress with Button Front", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("Dress with Shirt Collar", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("Black Dress Oxford", spec: piece(.top)))
        XCTAssertFalse(TitleGate.names("Jumper Dress", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("Denim Jumper", spec: piece(.top)))
        XCTAssertFalse(TitleGate.allows("連身裙", spec: bottoms))
        XCTAssertFalse(TitleGate.names("連身裙", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("連衣裙", spec: bottoms))
        XCTAssertTrue(TitleGate.names("半裙", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("Short Dress", spec: bottoms))
        XCTAssertFalse(TitleGate.names("Short Dress", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("Short Sleeve Dress", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("Jean Dress", spec: bottoms))
        XCTAssertFalse(TitleGate.names("Jean Dress", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("Polo Dress", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("Midi Dress with Button Front", spec: bottoms))
        XCTAssertTrue(TitleGate.allows("Dress Pants", spec: bottoms))
        XCTAssertTrue(TitleGate.names("Dress Pants", spec: bottoms))
        XCTAssertTrue(TitleGate.names("Dress Skirt", spec: bottoms))
        XCTAssertTrue(TitleGate.allows("ドレスパンツ", spec: bottoms))
        XCTAssertTrue(TitleGate.names("ドレスパンツ", spec: bottoms))
        XCTAssertTrue(TitleGate.names("ドレススカート", spec: bottoms))
        XCTAssertTrue(TitleGate.allows("ドレスパンツ（ブラック）", spec: bottoms))
        XCTAssertTrue(TitleGate.allows("ドレスパンツ レギュラー", spec: bottoms))
        XCTAssertTrue(TitleGate.names("ドレスパンツ レディース", spec: bottoms))
        XCTAssertTrue(TitleGate.allows("ワイドパンツ（ドレス）", spec: bottoms))
        XCTAssertTrue(TitleGate.names("ワイドパンツ（ドレス）", spec: bottoms))
        XCTAssertTrue(TitleGate.allows("チノパンツ（ドレスアップ）", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("ロングドレス（インナーパンツ付き）", spec: bottoms))
        XCTAssertFalse(TitleGate.names("ロングドレス（インナーパンツ付き）", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("ドレス（スカート付き）", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("ロングドレス", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("ショートドレス", spec: bottoms))
        XCTAssertFalse(TitleGate.names("ワイドスウェット", spec: bottoms))
        XCTAssertFalse(TitleGate.allows("ワイドスウェット", spec: bottoms))
        XCTAssertTrue(TitleGate.names("Parka", spec: piece(.outerwear)))
        XCTAssertTrue(TitleGate.names("カーディガン", spec: piece(.outerwear)))
        XCTAssertTrue(TitleGate.names("開襟衫", spec: piece(.outerwear)))
        XCTAssertTrue(TitleGate.allows("シャツジャケット", spec: piece(.outerwear)))
        XCTAssertFalse(TitleGate.names("開襟シャツ", spec: piece(.outerwear)))
        XCTAssertFalse(TitleGate.allows("開襟シャツ", spec: piece(.outerwear)))
        XCTAssertFalse(TitleGate.allows("開襟ポロ", spec: piece(.outerwear)))
        XCTAssertTrue(TitleGate.names("ローファー", spec: piece(.shoes)))
        XCTAssertTrue(TitleGate.names("パンプス", spec: piece(.shoes)))
        XCTAssertTrue(TitleGate.names("革靴", spec: piece(.shoes)))
        XCTAssertFalse(TitleGate.names("靴下", spec: piece(.shoes)))
        XCTAssertFalse(TitleGate.allows("靴下", spec: piece(.shoes)))
        XCTAssertTrue(TitleGate.allows("靴下", spec: piece(.accessory)))
        XCTAssertTrue(TitleGate.names("靴下", spec: piece(.accessory)))
        XCTAssertFalse(TitleGate.allows("革靴", spec: piece(.accessory)))
    }

    func testACheaperUnnamedPieceDoesNotReplaceTheGarment() {
        let look = plan(allowed: [.navy, .white, .black], base: .navy)
        let sets = Composer.composeMany(
            slotOffers: [
                .top: [
                    sampleOffer(id: "a", title: "Oxford shirt", color: .navy, price: 40),
                    sampleOffer(id: "b", title: "Oxford shirt", color: .white, price: 30),
                    sampleOffer(id: "c", title: "Linen shirt", color: .black, price: 25),
                    sampleOffer(id: "tote", title: "Canvas tote", color: .navy, price: 5),
                ],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(sets.first?.first?.chosen.id, "c")
        XCTAssertTrue(TitleGate.covers("Oxford shirt", words: TitleGate.queryWords("oxford shirt")))
        XCTAssertFalse(TitleGate.covers("Linen shirt", words: TitleGate.queryWords("oxford shirt")))
        XCTAssertEqual(TitleGate.queryWords("the oxford shirt"), ["oxford", "shirt"])
        let tops = SlotSpec(slot: .top, title: "Top", queries: [], include: ["top", "shirt"], exclude: [], required: true)
        XCTAssertEqual(TitleGate.hitCount("Stopwatch", spec: tops), 0)
        XCTAssertEqual(TitleGate.hitCount("Oxford shirt", spec: tops), 1)
    }

    func testAnotherLookDoesNotRepeatTheShownSets() {
        let look = LookPlan(
            slots: [spec(.top), spec(.shoes)],
            fallbackSlots: [],
            color: ColorPlan(base: .navy, accent: nil, allowed: [.navy, .white, .black], note: "Navy."),
            summary: "Classic",
            searchPhrase: "shirt"
        )
        let tops = [
            sampleOffer(id: "a", title: "Oxford shirt", color: .navy, price: 10),
            sampleOffer(id: "b", title: "Oxford shirt", color: .white, price: 20),
            sampleOffer(id: "c", title: "Oxford shirt", color: .black, price: 30),
        ]
        let shoes = [
            sampleOffer(id: "s1", title: "Leather shoe", slot: .shoes, color: .black, price: 40),
            sampleOffer(id: "s2", title: "Leather shoe", slot: .shoes, color: .white, price: 50),
            sampleOffer(id: "s3", title: "Leather shoe", slot: .shoes, color: .navy, price: 60),
        ]
        let offers: [GarmentSlot: [Offer]] = [.top: tops, .shoes: shoes]
        let first = Composer.composeMany(
            slotOffers: offers,
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: []
        )
        let shown = Set(first.flatMap { $0.map(\.chosen.productID) })
        let next = Composer.composeMany(
            slotOffers: offers,
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: shown,
            seed: 0
        )
        XCTAssertEqual(next.count, 1)
        let again = Set(next[0].map(\.chosen.productID))
        XCTAssertFalse(first.contains { Set($0.map(\.chosen.productID)) == again })

        let leftover = Composer.composeMany(
            slotOffers: offers,
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: ["a", "b", "s1", "s2"],
            seed: 1
        )
        XCTAssertEqual(leftover.map { $0.map(\.chosen.productID).sorted() }, [["c", "s3"]])
    }

    func testTwoChoicesStillChangeTheOutfit() {
        let look = LookPlan(
            slots: [spec(.top), spec(.shoes)],
            fallbackSlots: [],
            color: ColorPlan(base: .navy, accent: nil, allowed: [.navy, .black], note: "Navy."),
            summary: "Classic",
            searchPhrase: "shirt"
        )
        let offers: [GarmentSlot: [Offer]] = [
            .top: [
                sampleOffer(id: "cheap", title: "Oxford shirt", color: .navy, price: 10),
                sampleOffer(id: "other", title: "Oxford shirt", color: .black, price: 20),
            ],
            .shoes: [
                sampleOffer(id: "shoe", title: "Leather shoe", slot: .shoes, color: .black, price: 40),
            ],
        ]
        let first = Composer.composeMany(slotOffers: offers, plan: look, objective: .lowestPrice, currency: "USD", budget: 400, excluding: [])
        let shown = Set(first.flatMap { $0.map(\.chosen.productID) })
        let next = Composer.composeMany(
            slotOffers: offers,
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: shown,
            seed: 1,
            avoiding: first.map { Set($0.map(\.chosen.productID)) }
        )
        XCTAssertEqual(next.first?.first { $0.slot == .top }?.chosen.productID, "other")
    }

    func testTopAndBottomDoNotStayPaired() {
        let look = LookPlan(
            slots: [spec(.top), spec(.bottom)],
            fallbackSlots: [],
            color: ColorPlan(base: .navy, accent: nil, allowed: [.navy, .black], note: "Navy."),
            summary: "Classic",
            searchPhrase: "shirt"
        )
        let offers: [GarmentSlot: [Offer]] = [
            .top: [
                sampleOffer(id: "t0", title: "Oxford shirt", color: .navy, price: 10),
                sampleOffer(id: "t1", title: "Oxford shirt", color: .black, price: 20),
            ],
            .bottom: [
                sampleOffer(id: "b0", title: "Chino pants", slot: .bottom, color: .navy, price: 30),
                sampleOffer(id: "b1", title: "Chino pants", slot: .bottom, color: .black, price: 40),
            ],
        ]
        let first = Composer.composeMany(slotOffers: offers, plan: look, objective: .lowestPrice, currency: "USD", budget: 400, excluding: [])
        let shown = Set(first.flatMap { $0.map(\.chosen.productID) })
        let next = Composer.composeMany(
            slotOffers: offers,
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: shown,
            seed: 1,
            avoiding: first.map { Set($0.map(\.chosen.productID)) }
        )
        let again = Set(next[0].map(\.chosen.productID))
        XCTAssertFalse(first.contains { Set($0.map(\.chosen.productID)) == again })
    }

    func testRotationMovesToAnotherProduct() {
        let look = plan(allowed: [.navy, .white, .black], base: .navy)
        let offers = [
            sampleOffer(id: "a-navy", productID: "A", title: "Oxford shirt", color: .navy, price: 10),
            sampleOffer(id: "a-white", productID: "A", title: "Oxford shirt", color: .white, price: 12),
            sampleOffer(id: "b-black", productID: "B", title: "Oxford shirt", color: .black, price: 20),
        ]
        let next = Composer.composeMany(
            slotOffers: [.top: offers],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: ["A", "B"],
            seed: 0
        )
        XCTAssertEqual(next.first?.first?.chosen.productID, "B")
    }

    func testBudgetRepairKeepsTheReshuffledPiece() {
        let look = plan(allowed: [.navy, .black], base: .navy)
        let offers = [
            sampleOffer(id: "cheap", title: "Oxford shirt", color: .navy, price: 10),
            sampleOffer(id: "other", title: "Oxford shirt", color: .black, price: 80),
        ]
        let next = Composer.composeMany(
            slotOffers: [.top: offers],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 50,
            excluding: ["cheap", "other"],
            seed: 0
        )
        XCTAssertEqual(next.first?.first?.chosen.id, "other")
    }

    func testFallbackSkipsTheOpenSetRatherThanTheFirst() {
        let look = LookPlan(
            slots: [spec(.bottom)],
            fallbackSlots: [],
            color: ColorPlan(base: .navy, accent: nil, allowed: [.navy, .black], note: "Navy."),
            summary: "Classic",
            searchPhrase: "pants"
        )
        let offers = [
            sampleOffer(id: "cheap", title: "Chino pants", slot: .bottom, color: .navy, price: 30),
            sampleOffer(id: "other", title: "Chino pants", slot: .bottom, color: .black, price: 40),
        ]
        let next = Composer.composeMany(
            slotOffers: [.bottom: offers],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 400,
            excluding: ["cheap", "other"],
            seed: 1,
            avoiding: [["cheap"], ["other"]],
            openSet: ["other"]
        )
        XCTAssertEqual(next.first?.first?.chosen.id, "cheap")
    }

    func testAnotherSeedSearchesADifferentGarment() {
        var profile = ShopperProfile.sample
        profile.styles = [.classic]
        profile.climate = .mild
        let first = StyleEngine.plan(profile: profile, occasion: .everyday, seed: 0)
        let next = StyleEngine.plan(profile: profile, occasion: .everyday, seed: 1)
        XCTAssertEqual(first.slots.first { $0.slot == .top }?.queries.first, "oxford shirt")
        XCTAssertEqual(next.slots.first { $0.slot == .top }?.queries.first, "dress shirt")
        XCTAssertEqual(next.slots.first { $0.slot == .bottom }?.queries.first, "pleated pants")
    }

    func testSwapOffersADifferentProduct() {
        let look = plan(allowed: [.navy, .white, .black], base: .navy)
        let picks = Composer.compose(
            slotOffers: [
                .top: [
                    sampleOffer(id: "a-navy", productID: "A", title: "Oxford shirt", color: .navy, price: 10),
                    sampleOffer(id: "a-white", productID: "A", title: "Oxford shirt", color: .white, price: 12),
                    sampleOffer(id: "b-black", productID: "B", title: "Linen shirt", color: .black, price: 20),
                ],
            ],
            plan: look,
            objective: .lowestPrice,
            currency: "USD",
            budget: 200,
            excluding: []
        )
        XCTAssertEqual(picks.first?.chosen.productID, "A")
        XCTAssertEqual(picks.first?.alternates.map(\.productID), ["B"])
    }

    func testCatalogWindowSkipsClothesAlreadyShown() {
        let items = ["a", "b", "c", "d", "e", "f"]
        XCTAssertEqual(CatalogWindow.select(items, seed: 0, count: 3), ["a", "b", "c"])
        XCTAssertEqual(CatalogWindow.select(items, seed: 1, count: 3) { !["a", "b", "c"].contains($0) }, ["f", "d", "e"])
        XCTAssertEqual(CatalogWindow.select(items, seed: 0, count: 3) { $0 == "f" }, ["f", "a", "b"])
    }

    func testALivePriceReplacesTheSavedOne() {
        let shirt = sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 40)
        var sale = shirt
        sale.price = 20
        sale.compareAt = 40
        sale.lowStock = true
        let checked = Date(timeIntervalSince1970: 1_700_000_000)
        let bundle = outfitBundle([SlotPick(slot: .top, chosen: shirt, alternates: [])], createdAt: Date(timeIntervalSince1970: 1_600_000_000))
        let updated = FreshPrice.refresh(bundle, readings: [FreshPrice.key(shirt): .current([sale])], language: "en", now: checked)
        XCTAssertEqual(updated.id, bundle.id)
        XCTAssertEqual(updated.pieces.first?.chosen.price, 20)
        XCTAssertEqual(updated.pieces.first?.chosen.compareAt, 40)
        XCTAssertEqual(updated.total, 20)
        XCTAssertEqual(updated.savings, 20)
        XCTAssertTrue(updated.pieces.first?.chosen.lowStock ?? false)
        XCTAssertEqual(updated.createdAt, checked)
        var photo = shirt
        photo.imageURL = URL(string: "https://www.uniqlo.com/photo.jpg")
        var blank = sale
        blank.imageURL = nil
        let kept = FreshPrice.refresh(
            outfitBundle([SlotPick(slot: .top, chosen: photo, alternates: [])]),
            readings: [FreshPrice.key(photo): .current([blank])],
            language: "en",
            now: checked
        )
        XCTAssertEqual(kept.pieces.first?.chosen.imageURL, photo.imageURL)
        XCTAssertEqual(kept.pieces.first?.chosen.price, 20)
    }

    func testASoldOutSizeLeavesTheOutfit() {
        let shirt = sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 40)
        let bundle = outfitBundle([SlotPick(slot: .top, chosen: shirt, alternates: [])])
        let updated = FreshPrice.refresh(bundle, readings: [FreshPrice.key(shirt): .current([])], language: "en", now: Date())
        XCTAssertTrue(updated.pieces.isEmpty)
        XCTAssertEqual(updated.total, 0)
        XCTAssertEqual(updated.notice, "Oxford shirt (M) is no longer in stock.")
    }

    func testAFailedStoreCheckKeepsThePrice() {
        let shirt = sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 40)
        let created = Date(timeIntervalSince1970: 1_600_000_000)
        let bundle = outfitBundle([SlotPick(slot: .top, chosen: shirt, alternates: [])], createdAt: created)
        let updated = FreshPrice.refresh(bundle, readings: [FreshPrice.key(shirt): .unchanged], language: "en", now: Date())
        XCTAssertEqual(updated.pieces.first?.chosen.price, 40)
        XCTAssertEqual(updated.createdAt, created)
        XCTAssertNil(updated.notice)
    }

    func testADifferentColorDoesNotReplaceThePiece() {
        let shirt = sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 40)
        var white = shirt
        white.id = "other"
        white.colorName = "White"
        white.colorFamily = .white
        white.price = 10
        let bundle = outfitBundle([SlotPick(slot: .top, chosen: shirt, alternates: [])])
        let updated = FreshPrice.refresh(bundle, readings: [FreshPrice.key(shirt): .current([white])], language: "en", now: Date())
        XCTAssertTrue(updated.pieces.isEmpty)
    }

    func testAPriceInAnotherCurrencyStays() {
        let shirt = sampleOffer(id: "shirt", title: "Oxford shirt", color: .navy, price: 40)
        var yen = shirt
        yen.currency = "JPY"
        yen.price = 1990
        let bundle = outfitBundle([SlotPick(slot: .top, chosen: shirt, alternates: [])])
        let updated = FreshPrice.refresh(bundle, readings: [FreshPrice.key(shirt): .current([yen])], language: "en", now: Date())
        XCTAssertEqual(updated.pieces.first?.chosen.price, 40)
        XCTAssertEqual(updated.pieces.first?.chosen.currency, "USD")
    }

    func testAnUnreadableStorePageIsNotTreatedAsSoldOut() throws {
        let size = FitEngine.make(.sample)
        XCTAssertNil(ShopifyParser.stocked(from: Data("nope".utf8), domain: "www.allbirds.com", fallbackBrand: "Allbirds", slot: .shoes, size: size))
        XCTAssertEqual(ShopifyParser.stocked(from: Data(shopifyProductJS.utf8), domain: "www.allbirds.com", fallbackBrand: "Allbirds", slot: .shoes, size: size)?.count, 1)
        XCTAssertFalse(HongKongParser.answered(Data("nope".utf8)))
        XCTAssertTrue(HongKongParser.answered(Data(hongKongDetailJSON.utf8)))
        let xlStock = #"{"status":"ok","result":{"3":{"statusCode":"IN_STOCK","quantity":5}}}"#
        let kept = try FastRetailingParser.offers(
            detail: Data(detailJSON.utf8),
            stock: Data(xlStock.utf8),
            store: store,
            slot: .top,
            size: size,
            shoeLabels: .us,
            department: .womens,
            rating: nil,
            productID: "E1-000",
            fallbackName: "Oxford Shirt",
            savedPiece: true
        )
        XCTAssertEqual(kept.map(\.sizeLabel), ["XL"])
        XCTAssertThrowsError(try FastRetailingParser.offers(
            detail: Data(detailJSON.utf8),
            stock: Data("nope".utf8),
            store: store,
            slot: .top,
            size: size,
            shoeLabels: .us,
            department: .mens,
            rating: nil,
            productID: "E1-000",
            fallbackName: "Oxford Shirt",
            savedPiece: true
        ))
    }
}

private func outfitBundle(_ pieces: [SlotPick], createdAt: Date = Date(timeIntervalSince1970: 1_600_000_000)) -> OutfitBundle {
    OutfitBundle(
        id: UUID(),
        occasion: .everyday,
        objective: .bestMatch,
        pieces: pieces,
        currency: "USD",
        total: pieces.reduce(0) { $0 + $1.chosen.price },
        compareAtTotal: pieces.reduce(0) { $0 + ($1.chosen.compareAt ?? $1.chosen.price) },
        savings: 0,
        budget: 200,
        overBudget: false,
        summary: "Classic",
        fitNotes: [],
        notice: nil,
        missing: [],
        sourceLine: "In stock at Uniqlo.",
        compareLinks: [],
        marketName: "United States",
        shoppedMarketID: "us",
        createdAt: createdAt
    )
}

private func spec(_ slot: GarmentSlot) -> SlotSpec {
    SlotSpec(slot: slot, title: slot.title, queries: ["oxford shirt"], include: ["oxford", "shirt", "leather", "shoe"], exclude: StyleEngine.excludes(for: slot), required: true)
}

private func plan(allowed: Set<ColorFamily>, base: ColorFamily, accent: ColorFamily? = nil) -> LookPlan {
    LookPlan(
        slots: [spec(.top)],
        fallbackSlots: [],
        color: ColorPlan(base: base, accent: accent, allowed: allowed, note: "Navy."),
        summary: "Classic for work. Navy.",
        searchPhrase: "men's oxford shirt"
    )
}

private func sampleOffer(
    id: String,
    productID: String? = nil,
    title: String,
    slot: GarmentSlot = .top,
    color: ColorFamily,
    price: Double,
    sizeLabel: String? = nil
) -> Offer {
    Offer(
        id: id,
        productID: productID ?? id,
        title: title,
        brand: "Uniqlo",
        slot: slot,
        colorName: color.title,
        colorFamily: color,
        sizeLabel: sizeLabel ?? (slot == .shoes ? "9" : "M"),
        price: price,
        compareAt: nil,
        currency: "USD",
        imageURL: nil,
        productURL: URL(string: "https://www.uniqlo.com/us/en/products/\(id)/00")!,
        lowStock: false,
        rating: 4
    )
}

private let store = Storefront(
    brand: "Uniqlo",
    host: "www.uniqlo.com",
    country: "us",
    language: "en",
    clientID: "uq.us.web-spa"
)

private let detailJSON = """
{"status":"ok","result":{"name":"Oxford Shirt","productId":"E1-000","priceGroup":"00","genderName":"MEN","l2s":[
{"l2Id":"1","sales":true,"size":{"name":"M","displayCode":"004"},"color":{"name":"NAVY","displayCode":"69"},"prices":{"base":{"value":40,"currency":{"code":"USD"}},"promo":{"value":20,"currency":{"code":"USD"}},"isDualPrice":true}},
{"l2Id":"2","sales":true,"size":{"name":"M","displayCode":"004"},"color":{"name":"RED","displayCode":"05"},"prices":{"base":{"value":40,"currency":{"code":"USD"}},"promo":{"value":40,"currency":{"code":"USD"}},"isDualPrice":false}},
{"l2Id":"3","sales":true,"size":{"name":"XL","displayCode":"006"},"color":{"name":"NAVY","displayCode":"69"},"prices":{"base":{"value":40,"currency":{"code":"USD"}},"promo":{"value":40,"currency":{"code":"USD"}}}}
]}}
"""

private let stockJSON = """
{"status":"ok","result":{"1":{"statusCode":"IN_STOCK"},"2":{"statusCode":"IN_STOCK"},"3":{"statusCode":"STOCK_OUT"}}}
"""

private let countedDetailJSON = """
{"status":"ok","result":{"name":"Oxford Shirt","productId":"E2","priceGroup":"00","genderName":"MEN","l2s":[
{"l2Id":"1","sales":true,"size":{"name":"M","displayCode":"004"},"color":{"name":"NAVY","displayCode":"69"},"prices":{"base":{"value":40,"currency":{"code":"USD"}}}},
{"l2Id":"2","sales":true,"size":{"name":"M","displayCode":"004"},"color":{"name":"WHITE","displayCode":"00"},"prices":{"base":{"value":30,"currency":{"code":"USD"}}}},
{"l2Id":"3","sales":true,"size":{"name":"M","displayCode":"004"},"color":{"name":"BLACK","displayCode":"09"},"prices":{"base":{"value":25,"currency":{"code":"USD"}}}}
]}}
"""

private let countedStockJSON = """
{"status":"ok","result":{"1":{"statusCode":"IN_STOCK","quantity":0},"2":{"status":"IN_STOCK","quantity":"2"},"3":{"statusCode":"STOCK_OUT","quantity":4}}}
"""

private let hongKongSearchJSON = """
{"success":true,"resp":[{"productList":[{"productCode":"u0000000055637","name":"牛津襯衫","sex":"男裝","sex4enGB":"MEN","minPrice":149,"originPrice":199,"mainPic":"/hmall/test/u0000000055637/main/first/561/1.jpg","score":4.6,"stock":"Y"}],"productSum":1}]}
"""

private let hongKongDetailJSON = """
{"success":true,"resp":[{"spuInfo":{"rows":[
{"productId":"sku-s","enabledFlag":"Y","sizeText":"S","style":"白色","price":149,"varyPrice":149},
{"productId":"sku-m","enabledFlag":"Y","sizeText":"M","style":"黑色","price":149,"varyPrice":149},
{"productId":"sku-l","enabledFlag":"Y","sizeText":"L","style":"黑色","price":149,"varyPrice":149}
]},"stockInfo":{"skuStocks":{"sku-s":0,"sku-m":4,"sku-l":2}}}]}
"""

private let hongKongFlagJSON = """
{"success":true,"resp":[{"spuInfo":{"rows":[
{"productId":"sku-a","enabledFlag":"Y","sizeText":"M","style":"黑色","varyPrice":149,"stock":"Y"},
{"productId":"sku-b","enabledFlag":"Y","sizeText":"M","style":"白色","varyPrice":149,"stock":"Y"},
{"productId":"sku-c","enabledFlag":"Y","sizeText":"M","style":"灰色","varyPrice":149,"stock":"N"}
]},"stockInfo":{"skuStocks":{"sku-a":"Y","sku-b":0}}}]}
"""

private let hongKongNullJSON = """
{"success":true,"resp":[{"spuInfo":{"rows":[
{"productId":"sku-a","enabledFlag":"Y","sizeText":"M","style":"黑色","varyPrice":149},
{"productId":"sku-b","enabledFlag":"Y","sizeText":"M","style":"白色","varyPrice":149,"stock":null,"stockNum":2}
]},"stockInfo":{"skuStocks":{"sku-a":{"quantity":null,"available":4}}}}]}
"""

private let shopifyProductJS = """
{"title":"Men's Wool Runner","handle":"mens-wool-runner","vendor":"Allbirds","options":[{"name":"Size"}],"variants":[
{"id":1,"title":"8","available":false,"price":9800,"option1":"8"},
{"id":2,"title":"9","available":true,"price":9800,"option1":"9","featured_image":{"src":"https://cdn.shopify.com/runner.jpg"}}
]}
"""

private let shopifyBackorderJS = """
{"title":"Men's Wool Runner","handle":"mens-wool-runner","vendor":"Allbirds","options":[{"name":"Size"}],"variants":[
{"id":1,"title":"9","available":true,"price":9800,"option1":"9","inventory_quantity":0,"inventory_management":"shopify"},
{"id":2,"title":"9","available":true,"price":9800,"option1":"9","inventory_quantity":2,"inventory_management":"shopify","featured_image":{"src":"https://cdn.shopify.com/runner.jpg"}}
]}
"""

private let shopifyJSON = """
{"resources":{"results":{"products":[{"title":"Men's Wool Runner","handle":"mens-wool-runner","vendor":"Allbirds","available":true,"price":"98.00","image":"https://cdn.shopify.com/runner.jpg","url":"/products/mens-wool-runner","options":[{"name":"Size"}],"variants":[
{"title":"8","price":"98.00","available":false,"option1":"8"},
{"title":"9","price":"98.00","available":true,"option1":"9"}
]}]}}}
"""
