//
//  Utility.swift
//  monetate-ios-sdk
//
//  Created by Umar Sayyed on 12/11/20.
//  Copyright © 2020 Monetate. All rights reserved.
//

import Foundation


class Utility {
    
    static func processEvent (context:ContextEnum, data: MEvent, mqueue: [ContextEnum: MEvent]) -> Future<[ContextEnum: MEvent], Error> {
        var queue = mqueue
        let promise = Promise<[ContextEnum: MEvent], Error>()
        switch context {
        case .RecClicks:
            queue[.RecClicks] = data
            promise.succeed(value: queue)
            break
        case .RecImpressions:
            queue[.RecImpressions] = data
            promise.succeed(value: queue)
            break
        case .Impressions:
            queue[.Impressions] = data
            promise.succeed(value: queue)
            break
        case .PageEvents:
            queue[.PageEvents] = data
            promise.succeed(value: queue)
            break
        case .ProductDetailView:
            if let event = queue[.ProductDetailView] as? ProductDetailView, let prod1 = event.products ,let data = data as? ProductDetailView, let prod2 = data.products,
               let merged = ProductDetailView(products: ProductDetailView.merge(first: prod1, second: prod2)) {
                queue[.ProductDetailView] = merged
            } else {
                queue[.ProductDetailView] = data
            }
            promise.succeed(value: queue)
            break
        case .ProductThumbnailView:
            if let event = queue[.ProductThumbnailView] as? ProductThumbnailView, let data = data as? ProductThumbnailView {
                queue[.ProductThumbnailView] = ProductThumbnailView(products: event.products.union(data.products))
            }else {
                queue[.ProductThumbnailView] = data
            }
            promise.succeed(value: queue)
            break
        case .Cart:
            if let key = queue[.Cart] as? Cart, let lines1 = key.cartLines, let data = data as? Cart, let lines2 = data.cartLines,
               let merged = Cart(cartLines: Cart.merge(first: lines1, second: lines2)) {
                queue[.Cart] = merged
            }else {
                queue[.Cart] = data
            }
            promise.succeed(value: queue)
            break
        case .AddToCart:
            if let key = queue[.AddToCart] as? AddToCart, let lines1 = key.cartLines, let data = data as? AddToCart, let lines2 = data.cartLines,
               let merged = AddToCart(cartLines: AddToCart.merge(first: lines1, second: lines2)) {
                queue[.AddToCart] = merged
            }  else {
                queue[.AddToCart] = data
            }
            promise.succeed(value: queue)
            break
        case .Purchase:
            if let event = queue[.Purchase] as? Purchase, let lines1 = event.purchaseLines, let data = data as? Purchase, let lines2 = data.purchaseLines,
               let merged = Purchase(purchaseId: event.purchaseId, purchaseLines: Purchase.merge(first: lines1, second: lines2)) {
                queue[.Purchase] = merged
            } else {
                queue[.Purchase] = data
            }
            promise.succeed(value: queue)
            break
        case .Metadata:
            if let event = queue[.Metadata] as? Metadata, let data = data as? Metadata {
                queue[.Metadata] = Metadata(metadata: Metadata.merge(first: event.metadata, second: data.metadata))
            } else {
                queue[.Metadata] = data
            }
            promise.succeed(value: queue)
            break
        case .CustomVariables:
            if let event = queue[.CustomVariables] as? CustomVariables, let data = data as? CustomVariables,
               let merged = CustomVariables(customVariables: CustomVariables.merge(first: event.customVariables, second: data.customVariables)) {
                queue[.CustomVariables] = merged
            } else {
                queue[.CustomVariables] = data
            }
            promise.succeed(value: queue)
            break
            
        default:
            queue[context] = data
            promise.succeed(value: queue)
        }
        return promise.future
    }
    static func mergedQueue(context: ContextEnum, data: MEvent, mqueue: [ContextEnum: MEvent]) -> [ContextEnum: MEvent] {
        return processEvent(context: context, data: data, mqueue: mqueue).value ?? mqueue
    }
    
    static func isSameEvent(_ lhs: MEvent, _ rhs: MEvent, for context: ContextEnum) -> Bool {
        guard let lhsJSON = createEventBody(queue: [context: lhs]).first,
              let rhsJSON = createEventBody(queue: [context: rhs]).first else {
            return false
        }
        return NSDictionary(dictionary: lhsJSON).isEqual(to: rhsJSON)
    }
    
    static func createEventBody(queue: [ContextEnum: MEvent]) -> [[String: Any]] {
        var json: [[String: Any]] = []
        
        for (key, val) in queue {
            var data: Data?
            
            switch key {
            case .CustomVariables:
                data = try? JSONEncoder().encode(val as? CustomVariables)
            case .PageView:
                data = try? JSONEncoder().encode(val as? PageView)
            case .Language:
                data = try? JSONEncoder().encode(val as? Language)
            case .RecClicks:
                data = try? JSONEncoder().encode(val as? RecClicks)
            case .RecImpressions:
                data = try? JSONEncoder().encode(val as? RecImpressions)
            case .Impressions:
                data = try? JSONEncoder().encode(val as? Impressions)
            case .PageEvents:
                data = try? JSONEncoder().encode(val as? PageEvents)
            case .Referrer:
                data = try? JSONEncoder().encode(val as? Referrer)
            case .UserAgent:
                data = try? JSONEncoder().encode(val as? UserAgent)
            case .Coordinates:
                data = try? JSONEncoder().encode(val as? Coordinates)
            case .ScreenSize:
                data = try? JSONEncoder().encode(val as? ScreenSize)
            case .IpAddress:
                data = try? JSONEncoder().encode(val as? IPAddress)
            case .Cart:
                data = try? JSONEncoder().encode(val as? Cart)
            case .AddToCart:
                data = try? JSONEncoder().encode(val as? AddToCart)
            case .ProductDetailView:
                data = try? JSONEncoder().encode(val as? ProductDetailView)
            case .ProductThumbnailView:
                data = try? JSONEncoder().encode(val as? ProductThumbnailView)
            case .Purchase:
                data = try? JSONEncoder().encode(val as? Purchase)
            case .DecisionRequest:
                data = try? JSONEncoder().encode(val as? DecisionRequest)
            case .Metadata:
                data = try? JSONEncoder().encode(val as? Metadata)
//                if let metadataObj = val as? Metadata {
//                    data = metadataObj.encodeForLanguage()
//                }
            }
            
            if let validData = data, let dict = validData.toJSON() {
                json.append(dict)
            } else {
                Log.error("Failed to encode or convert \(key) to JSON dictionary")
            }
        }
        
        return json
    }

}

class DecimalNormalizer {
    
    /// DECIMAL VALIDATION: Normalize string value to 2 decimal places
    static func normalizeValue(_ value: String) -> String {
        let pattern = "^\\d+(\\.\\d+)?$"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              regex.firstMatch(in: value, range: NSRange(value.startIndex..<value.endIndex, in: value)) != nil else {
            Log.error("DECIMAL VALIDATION FAILED - Invalid value format: \(value)")
            return ""
        }
        
        guard let decimal = Decimal(string: value) else {
            Log.error("DECIMAL VALIDATION FAILED - Failed to parse decimal: \(value)")
            return ""
        }
        
        let handler = NSDecimalNumberHandler(roundingMode: .plain, scale: 2,
                                            raiseOnExactness: false, raiseOnOverflow: false,
                                            raiseOnUnderflow: false, raiseOnDivideByZero: false)
        let rounded = NSDecimalNumber(decimal: decimal).rounding(accordingToBehavior: handler) as Decimal
        
        if abs(rounded) >= Decimal(1_000_000_000) {
            Log.error("DECIMAL VALIDATION FAILED - Value exceeds 9 integer digits: \(value)")
            return ""
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = false
        formatter.numberStyle = .decimal
        
        guard let formatted = formatter.string(from: NSDecimalNumber(decimal: rounded)) else {
            Log.error("DECIMAL VALIDATION FAILED - Failed to format normalized value")
            return ""
        }
        
        return formatted
    }
    
    /// DECIMAL VALIDATION: Normalize Decimal value to 2 decimal places
    static func normalizeDecimal(_ decimal: Decimal) -> String {
        guard !decimal.isNaN, decimal >= 0 else {
            Log.error("DECIMAL VALIDATION FAILED - Invalid Decimal value: \(decimal)")
            return ""
        }
        
        let handler = NSDecimalNumberHandler(roundingMode: .plain, scale: 2,
                                            raiseOnExactness: false, raiseOnOverflow: false,
                                            raiseOnUnderflow: false, raiseOnDivideByZero: false)
        let rounded = NSDecimalNumber(decimal: decimal).rounding(accordingToBehavior: handler) as Decimal
        if abs(rounded) >= Decimal(1_000_000_000) {
            Log.error("DECIMAL VALIDATION FAILED - Value exceeds 9 integer digits: \(decimal)")
            return ""
        }
        
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = false
        formatter.numberStyle = .decimal
        
        guard let formatted = formatter.string(from: NSDecimalNumber(decimal: rounded)) else {
            Log.error("DECIMAL VALIDATION FAILED - Failed to format normalized value: \(decimal)")
            return ""
        }
        
        return formatted
    }
}
