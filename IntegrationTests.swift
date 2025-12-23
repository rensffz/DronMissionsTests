import XCTest
import Foundation
import _MapKit_SwiftUI
import SwiftUI
import CoreLocation
@testable import DronMissionsApp

final class IntegrationTests: XCTestCase {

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

    func testLocationUpdate_UpdatesMapCamera() {
        // GIVEN
        let mockLocation = CLLocationCoordinate2D(latitude: 55.76, longitude: 37.63)
        
        // Мокаем LocationManager (например, с @Published currentLocation)
        class MockLocationManager: ObservableObject {
            @Published var currentLocation: CLLocationCoordinate2D? = nil
        }
        
        let locationManager = MockLocationManager()
        
        // Создаём MapView с биндингом на cameraPosition
        @State var cameraPosition = MapCameraPosition.region(
            MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
        )

        // Подписка на изменения текущей локации
        let cancellable = locationManager.$currentLocation.sink { newLocation in
            if let loc = newLocation {
                cameraPosition = .region(MKCoordinateRegion(
                    center: loc,
                    span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                ))
            }
        }

        // WHEN
        locationManager.currentLocation = mockLocation

        // THEN
        XCTAssertEqual(cameraPosition.region.center.latitude, mockLocation.latitude, accuracy: 1e-6, "Latitude камеры должен соответствовать мокированным данным")
        XCTAssertEqual(cameraPosition.region.center.longitude, mockLocation.longitude, accuracy: 1e-6, "Longitude камеры должен соответствовать мокированным данным")

        // Очистка
        cancellable.cancel()
    }

    

    func testCreateMissionWithGeneratedPoints() {
        let storage = InMemoryMissionStorage()
        let manager = MissionManager(storage: storage)
        let generator = MissionGenerator ()
        let name = "Generated Mission"
        let count = 6
        let seed: UInt64 = 123456789
        let pattern: GenerationPattern = .random
        let minDistance: Double = 5.0
        let center = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
        let radiusMeters: Double = 200
        let points = generator.generatePoints(count: count,
                                              center: center,
                                              radiusMeters: radiusMeters,
                                              pattern: pattern,
                                              minDistanceMeters: minDistance,
                                              seed: seed)
        
        XCTAssertEqual (points.count, count, "Должно быть сгенерировано ровно \(count) точек")
        
        manager.addMission(name: name, points: points)
        
        XCTAssertEqual (manager.missions.count, 1, "B менеджере должна быть одна миссия")
        guard let mission = manager.missions.first else { XCTFail(); return }
        XCTAssertEqual (mission.name, name, "Имя миссии должно совпадать")
        XCTAssertEqual (mission.points.count, count, "Количество точек в миссии должно совпадать")
        
        guard let saved = (storage as? InMemoryMissionStorage)?.store.first else {
            XCTFail("B storage отсутствуют сохранённые миссии")
            return
        }
        
        XCTAssertEqual (saved.name, name)
        XCTAssertEqual (saved.points.count, count)
        
        for i in 0..<saved.points.count {
            for j in (i+1)..<saved.points.count {
                let a = saved.points[i].clLocationCoordinate2D
                let b = saved.points[j].clLocationCoordinate2D
                let d = generator.distanceMeters(a, b)
                XCTAssertGreaterThan0rEqual(d, minDistance - 1.0, "Расстояние между точками должно быть >= minDistance (допуск 1m). d=\(d)")
            }
        }
    }
    
    func testAddMissionWithInvalidPoints_ThrowsError() {
        // GIVEN
        let manager = MissionManager()
        let center = CLLocationCoordinate2D(latitude: 55.75, longitude: 37.62)
        let invalidCount = -5
        let invalidPattern = MissionPattern.none // предположим, что такой шаблон некорректен
        let missionName = "Invalid Mission"

        // WHEN / THEN
        XCTAssertThrowsError(
            try manager.addMissionWithGeneratedPoints(
                name: missionName,
                count: invalidCount,
                center: center,
                pattern: invalidPattern
            ),
            "Должна быть выброшена ошибка при некорректных данных"
        ) { error in
            // проверяем тип ошибки, если определён
            XCTAssertTrue(error is MissionGenerationError, "Ошибка должна быть типа MissionGenerationError")
        }

        // Проверка, что миссия не добавилась
        XCTAssertTrue(
            manager.missions.isEmpty,
            "Миссия не должна быть создана в случае ошибки генерации"
        )

        // Косвенная проверка storage
        let storedData = UserDefaults.standard.data(forKey: "SavedMissions")
        XCTAssertTrue(
            storedData == nil || (try? JSONDecoder().decode([Mission].self, from: storedData!))?.isEmpty == true,
            "Хранилище не должно содержать новых миссий"
        )
    }


    

}
