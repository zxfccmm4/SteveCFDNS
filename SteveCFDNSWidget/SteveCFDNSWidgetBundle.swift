import WidgetKit
import SwiftUI

@main
struct SteveCFDNSWidgetBundle: WidgetBundle {
    var body: some Widget {
        ZoneStatusWidget()
        TrafficOverviewWidget()
        TrafficMetricsWidget()
        TrafficTrendWidget()
        ZoneHealthWidget()
        ZoneMonitorWidget()
        MultiZoneCompareWidget()
        ZoneHighlightWidget()
    }
}
