// stub module Accessibility (local harness only) — AX chart descriptor API
// modeled from the original binary's imports:
//   AXChartDescriptor.init(title:summary:xAxis:yAxis:additionalAxes:series:)
//   AXCategoricalDataAxisDescriptor.init(title:categoryOrder:)
//   AXNumericDataAxisDescriptor.init(title:range:gridlinePositions:
//                                   valueDescriptionProvider:)
//   AXDataPoint.init(x:y:additionalValues:label:)
//   AXChartSeriesDescriptor(name:isContinuous:dataPoints:)  [objc init]

public class AXChartDescriptor {
    public init(title: String?, summary: String?,
                xAxis: AXDataAxisDescriptor?,
                yAxis: AXNumericDataAxisDescriptor?,
                additionalAxes: [AXDataAxisDescriptor],
                series: [AXDataSeriesDescriptor]) { fatalError() }
}

public class AXDataAxisDescriptor { }

public class AXCategoricalDataAxisDescriptor: AXDataAxisDescriptor {
    public init(title: String, categoryOrder: [String]) { fatalError() }
}

public class AXNumericDataAxisDescriptor: AXDataAxisDescriptor {
    public init(title: String, range: ClosedRange<Double>,
                gridlinePositions: [Double],
                valueDescriptionProvider: @escaping (Double) -> String) { fatalError() }
}

public class AXDataPoint {
    public init(x: String, y: Double? = nil,
                additionalValues: [AXDataPoint.Value] = [],
                label: String? = nil) { fatalError() }
    public struct Value { }
}

public class AXChartSeriesDescriptor {
    public init(name: String, isContinuous: Bool, dataPoints: [AXDataPoint]) { fatalError() }
}

public class AXDataSeriesDescriptor {
    public init(name: String, isContinuous: Bool, dataPoints: [AXDataPoint]) { fatalError() }
}
