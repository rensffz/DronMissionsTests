//
//  DronMissionsAppTests.swift
//  DronMissionsAppTests
//
//  Created by Анастасия Сергеева on 17.05.2025.
//

import XCTest
import CoreLocation
@testable import DronMissionsApp

final class DronMissionsAppTests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testExample() throws {
        // This is an example of a functional test case.
        // Use XCTAssert and related functions to verify your tests produce the correct results.
        // Any test you write for XCTest can be annotated as throws and async.
        // Mark your test throws to produce an unexpected failure when your test encounters an uncaught error.
        // Mark your test async to allow awaiting for asynchronous code to complete. Check the results with assertions afterwards.
    }

    func testPerformanceExample() throws {
        // This is an example of a performance test case.
        self.measure {
            // Put the code you want to measure the time of here.
        }
    }

    func testAddMission() {
        let manager = MissionManager()
        manager.missions.removeAll()

        manager.addMission(name: "Test", points: [])
        XCTAssertEqual(manager.missions.count, 1)
        XCTAssertEqual(manager.missions.first?.name, "Test")
    }

    func testUpdateMission() {
        let manager = MissionManager()
        let point = CLLocationCoordinate2D(latitude: 55.0, longitude: 37.0)
        manager.addMission(name: "Old", points: [point])

        guard let mission = manager.missions.first else {
            XCTFail("Mission not added")
            return
        }

        let newPoints = [CLLocationCoordinate2D(latitude: 1.0, longitude: 2.0)]
        manager.updateMission(original: mission, newName: "New", newPoints: newPoints)

        XCTAssertEqual(manager.missions.first?.name, "New")
        XCTAssertEqual(manager.missions.first?.points.first?.latitude, 1.0)
    }
    
    func testUpdateMission_Positive() {
        let originalPoints: [CLLocationCoordinate2D] = [
            CLLocationCoordinate2D(latitude: 55.75, longitude: 37.61),
            CLLocationCoordinate2D(latitude: 55.76, longitude: 37.62)
        ]

        let manager = MissionManager()
        manager.addMission(
            name: "Original Mission",
            points: originalPoints
        )
    
        guard let originalMission = manager.missions.first else {
            XCTFail("Mission not added")
            return
        }

        let newName = "Updated Mission"
        let newPoints: [CLLocationCoordinate2D] = [
            CLLocationCoordinate2D(latitude: 59.93, longitude: 30.31),
            CLLocationCoordinate2D(latitude: 59.94, longitude: 30.32),
            CLLocationCoordinate2D(latitude: 59.95, longitude: 30.33)
        ]

        manager.updateMission(
            original: originalMission,
            newName: newName,
            newPoints: newPoints
        )

        XCTAssertEqual(manager.missions.count, 1, "Количество миссий не должно измениться")

        guard let updatedMission = manager.missions.first else {
            XCTFail("Обновлённая миссия должна существовать")
            return
        }

        // id сохраняется
        XCTAssertEqual(
            updatedMission.id,
            originalMission.id,
            "ID миссии должен сохраниться при обновлении"
        )

        // данные обновлены
        XCTAssertEqual(
            updatedMission.name,
            newName,
            "Имя миссии должно быть обновлено"
        )

        XCTAssertEqual(
            updatedMission.points.count,
            newPoints.count,
            "Количество точек должно соответствовать новым данным"
        )

        // косвенная проверка обновления storage:
        // если save вызывается внутри updateMission,
        // то состояние missions уже является источником истины
        XCTAssertNotEqual(
            updatedMission.points.count,
            originalPoints.count,
            "Старые данные не должны сохраняться"
        )
    }

    func testUpdateMission_Negative_MissionNotFound() {

        let manager = MissionManager()

        let originalPoint = CLLocationCoordinate2D(latitude: 55.0, longitude: 37.0)
        manager.addMission(name: "Existing Mission", points: [originalPoint])

        guard let existingMission = manager.missions.first else {
            XCTFail("Mission not added")
            return
        }

        // создаём фиктивную миссию с другим id
        let fakeMission = Mission(
            id: UUID(), // гарантированно другой id
            name: "Fake Mission",
            points: []
        )

        let newPoints = [
            CLLocationCoordinate2D(latitude: 1.0, longitude: 2.0)
        ]

        manager.updateMission(
            original: fakeMission,
            newName: "Updated Name",
            newPoints: newPoints
        )

        XCTAssertEqual(
            manager.missions.count,
            1,
            "Количество миссий не должно измениться"
        )

        guard let storedMission = manager.missions.first else {
            XCTFail("Mission unexpectedly removed")
            return
        }

        // данные НЕ должны измениться
        XCTAssertEqual(
            storedMission.id,
            existingMission.id,
            "ID существующей миссии не должен измениться"
        )

        XCTAssertEqual(
            storedMission.name,
            "Existing Mission",
            "Имя миссии не должно измениться"
        )

        XCTAssertEqual(
            storedMission.points.count,
            1,
            "Точки маршрута не должны измениться"
        )

        XCTAssertEqual(
            storedMission.points.first?.latitude,
            originalPoint.latitude,
            "Координаты не должны измениться"
        )
    }
    
    func testLoadMissions_Positive() {
        // GIVEN
        let saveKey = "SavedMissions"
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: saveKey)

        let points: [CLLocationCoordinate2D] = [
            CLLocationCoordinate2D(latitude: 55.75, longitude: 37.61),
            CLLocationCoordinate2D(latitude: 55.76, longitude: 37.62)
        ]

        let mission = Mission(
            id: UUID(),
            name: "Test Mission",
            points: points
        )

        let missions = [mission]

        // корректный JSON
        let encodedData: Data
        do {
            encodedData = try JSONEncoder().encode(missions)
        } catch {
            XCTFail("Failed to encode missions")
            return
        }

        defaults.set(encodedData, forKey: saveKey)

        // WHEN
        let manager = MissionManager() // init вызывает loadMissions()

        // THEN
        XCTAssertEqual(
            manager.missions.count,
            1,
            "Должна быть загружена одна миссия"
        )

        let loadedMission = manager.missions.first

        XCTAssertEqual(
            loadedMission?.id,
            mission.id,
            "ID должен совпадать с сохранённым"
        )

        XCTAssertEqual(
            loadedMission?.name,
            "Test Mission",
            "Имя миссии должно корректно декодироваться"
        )

        XCTAssertEqual(
            loadedMission?.points.count,
            points.count,
            "Количество точек должно совпадать"
        )

        XCTAssertEqual(
            loadedMission?.points.first?.latitude,
            points.first?.latitude,
            "Координаты должны корректно декодироваться"
        )
    }
    
    func testLoadMissions_InvalidData() {
        // GIVEN
        let saveKey = "SavedMissions"
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: saveKey)

        // Некорректные данные (не JSON миссий)
        let invalidData = "This is not valid JSON".data(using: .utf8)
        defaults.set(invalidData, forKey: saveKey)

        // WHEN
        let manager = MissionManager()

        // THEN
        XCTAssertTrue(
            manager.missions.isEmpty,
            "missions должны остаться пустыми при некорректных данных"
        )
    }

    func testLoadMissions_NoData() {
        // GIVEN
        let saveKey = "SavedMissions"
        let defaults = UserDefaults.standard

        // гарантируем отсутствие данных в хранилище
        defaults.removeObject(forKey: saveKey)

        // WHEN
        let manager = MissionManager() // init вызывает loadMissions()

        // THEN
        XCTAssertTrue(
            manager.missions.isEmpty,
            "missions должен быть пустым при отсутствии данных в хранилище"
        )
    }

    func testDeleteMission_Positive() {
        // GIVEN
        let saveKey = "SavedMissions"
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: saveKey)

        let manager = MissionManager()

        let point1 = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.61)
        let point2 = CLLocationCoordinate2D(latitude: 55.76, longitude: 37.62)

        manager.addMission(name: "Delete Mission", points: [point1])
        manager.addMission(name: "Mission", points: [point2])

        XCTAssertEqual(
            manager.missions.count,
            2,
            "Перед удалением должно быть 2 миссии"
        )

        guard let missionToDelete = manager.missions.first else {
            XCTFail("Mission to delete not found")
            return
        }

        // WHEN
        manager.deleteMission(missionToDelete)

        // THEN
        XCTAssertEqual(
            manager.missions.count,
            1,
            "После удаления должна остаться одна миссия"
        )

        XCTAssertFalse(
            manager.missions.contains { $0.id == missionToDelete.id },
            "Удалённая миссия не должна присутствовать в массиве"
        )

        // косвенная проверка обновления storage
        let storedData = defaults.data(forKey: saveKey)
        XCTAssertNotNil(
            storedData,
            "Хранилище должно быть обновлено после удаления"
        )

        if let data = storedData,
           let decoded = try? JSONDecoder().decode([Mission].self, from: data) {
            XCTAssertEqual(
                decoded.count,
                1,
                "В хранилище должна сохраниться одна миссия"
            )
        } else {
            XCTFail("Не удалось декодировать данные из хранилища")
        }
    }

    func testDuplicateMission_Positive() {
        // GIVEN
        let saveKey = "SavedMissions"
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: saveKey)

        let manager = MissionManager()

        let points: [CLLocationCoordinate2D] = [
            CLLocationCoordinate2D(latitude: 55.75, longitude: 37.61),
            CLLocationCoordinate2D(latitude: 55.76, longitude: 37.62)
        ]

        manager.addMission(name: "Name", points: points)

        XCTAssertEqual(
            manager.missions.count,
            1,
            "Перед дублированием должна существовать одна миссия"
        )

        guard let originalMission = manager.missions.first else {
            XCTFail("Original mission not found")
            return
        }

        // WHEN
        manager.duplicateMission(originalMission)

        // THEN
        XCTAssertEqual(
            manager.missions.count,
            2,
            "После дублирования должно быть две миссии"
        )

        let duplicatedMission = manager.missions.last

        XCTAssertNotNil(
            duplicatedMission,
            "Дублированная миссия должна существовать"
        )

        // новый id
        XCTAssertNotEqual(
            duplicatedMission?.id,
            originalMission.id,
            "ID дублированной миссии должен быть новым"
        )

        // остальные поля совпадают
        XCTAssertEqual(
            duplicatedMission?.name,
            "Name 2",
            "Имя дублированной миссии должно быть <<Name 2>>"
        )

        XCTAssertEqual(
            duplicatedMission?.points.count,
            originalMission.points.count,
            "Количество точек должно совпадать"
        )

        XCTAssertEqual(
            duplicatedMission?.points.first?.latitude,
            originalMission.points.first?.latitude,
            "Координаты точек должны совпадать"
        )

        // косвенная проверка обновления storage
        let storedData = defaults.data(forKey: saveKey)
        XCTAssertNotNil(
            storedData,
            "Хранилище должно быть обновлено после дублирования"
        )
    }

    func testGenerateMissionPoints_Circle_Positive() {
        // GIVEN
        let manager = MissionManager()

        let count = 8
        let center = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
        let radius: Double = 0.01

        let pattern = MissionPattern.circle(radius: radius)

        // WHEN
        let points = manager.generateMissionPoints(
            count: count,
            center: center,
            pattern: pattern
        )

        manager.addMission(
            name: "Circle Mission",
            points: points
        )

        // THEN — проверка генерации
        XCTAssertEqual(
            points.count,
            count,
            "Должно быть сгенерировано ровно count точек"
        )

        // геометрическая проверка: каждая точка лежит на окружности
        for point in points {
            let distance = hypot(
                point.latitude - center.latitude,
                point.longitude - center.longitude
            )

            XCTAssertEqual(
                distance,
                radius,
                accuracy: 1e-6,
                "Каждая точка должна лежать на окружности заданного радиуса"
            )
        }

        // THEN — проверка записи в миссию
        XCTAssertEqual(
            manager.missions.count,
            1,
            "Миссия должна быть создана"
        )

        let mission = manager.missions.first

        XCTAssertEqual(
            mission?.points.count,
            count,
            "Точки должны быть сохранены в миссии"
        )
    }

    func testGenerateMissionPoints_Sine_Positive() {
        // GIVEN
        let manager = MissionManager()

        let count = 10
        let center = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
        let amplitude: Double = 0.01
        let frequency: Double = 1.0

        let pattern = MissionPattern.sinus(amplitude: amplitude, frequency: frequency)

        // WHEN
        let points = manager.generateMissionPoints(
            count: count,
            center: center,
            pattern: pattern
        )

        manager.addMission(
            name: "Sine Mission",
            points: points
        )

        // THEN — проверка количества точек
        XCTAssertEqual(
            points.count,
            count,
            "Должно быть сгенерировано ровно count точек"
        )

        // THEN — проверка геометрии синусоиды
        for (i, point) in points.enumerated() {
            let expectedLongitude = center.longitude + Double(i) * (0.01) // пример шага
            let expectedLatitude = center.latitude + amplitude * sin(frequency * Double(i))

            XCTAssertEqual(
                point.longitude,
                expectedLongitude,
                accuracy: 1e-6,
                "Долгота точки должна соответствовать шаблону синусоиды"
            )

            XCTAssertEqual(
                point.latitude,
                expectedLatitude,
                accuracy: 1e-6,
                "Широта точки должна соответствовать шаблону синусоиды"
            )
        }

        // THEN — проверка записи в миссию
        XCTAssertEqual(
            manager.missions.count,
            1,
            "Миссия должна быть создана"
        )

        let mission = manager.missions.first

        XCTAssertEqual(
            mission?.points.count,
            count,
            "Точки должны быть сохранены в миссии"
        )
    }

    func testGenerateMissionPoints_Line_Positive() {
        // GIVEN
        let manager = MissionManager()

        let count = 5
        let center = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
        let step: Double = 0.01

        let pattern = MissionPattern.line(step: step) // предполагаемый шаблон прямой

        // WHEN
        let points = manager.generateMissionPoints(
            count: count,
            center: center,
            pattern: pattern
        )

        manager.addMission(
            name: "Line Mission",
            points: points
        )

        // THEN — проверка количества точек
        XCTAssertEqual(points.count, count, "Должно быть сгенерировано ровно count точек")

        // геометрическая проверка: точки на линии (например, изменяется longitude)
        for (i, point) in points.enumerated() {
            let expectedLongitude = center.longitude + Double(i) * step
            let expectedLatitude = center.latitude

            XCTAssertEqual(point.longitude, expectedLongitude, accuracy: 1e-6, "Долгота должна соответствовать прямой")
            XCTAssertEqual(point.latitude, expectedLatitude, accuracy: 1e-6, "Широта должна совпадать с начальной")
        }

        // THEN — проверка сохранения в миссии
        XCTAssertEqual(manager.missions.count, 1, "Миссия должна быть создана")
        XCTAssertEqual(manager.missions.first?.points.count, count, "Точки должны быть сохранены в миссии")
    }

    func testGenerateMissionPoints_InvalidParameters() {
        // GIVEN
        let manager = MissionManager()

        let center = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
        let invalidCount = -5 // некорректное значение
        let invalidPattern = MissionPattern.none
        // проверка контролируемой ошибки
        XCTAssertThrowsError(
            try manager.generateMissionPoints(
                count: invalidCount,
                center: center,
                pattern: invalidPattern
            ),
            "Должна быть выброшена ошибка при некорректных параметрах"
        ) { error in
            XCTAssertTrue(error is MissionGenerationError.invalidParameters, "Ошибка должна быть типа MissionGenerationError")
        }
    }
    
}
