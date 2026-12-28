
//
//  File.swift
//  monetate-ios-sdk-example
//
//  Created by Umar Sayyed on 30/09/20.
//  Copyright © 2020 Monetate. All rights reserved.
//

import Foundation

/** Represents set of items in a cart.  */
public class Cart: Codable, MEvent {
    
    public let eventType: String
    
    public var cartLines: [CartLine]?
    
    public init?(cartLines: [CartLine]?) {
        guard var lines = cartLines, !lines.isEmpty else {
            return nil
        }
        
        lines = lines.filter { line in
            if line.value.isEmpty {
                Log.error("DECIMAL VALIDATION FAILED - Dropping invalid CartLine: sku=\(line.sku), pid=\(line.pid), original_value=INVALID")
                return false
            }
            return true
        }
        
        guard !lines.isEmpty else {
            return nil
        }
        eventType = "monetate:context:Cart"
        self.cartLines = lines
    }
    
    static func merge (first: [CartLine], second: [CartLine]) -> [CartLine] {
        let merged = Array(Dictionary([first, second].joined().map { ($0.pid, $0)}, uniquingKeysWith: { $1 }).values)
        return merged
    }
    
}

/** Represents an item to be added into cart.  */
public class AddToCart: Codable, MEvent {
    public let eventType: String
    public var cartLines: [CartLine]?
    public init?(cartLines: [CartLine]?) {
        guard var lines = cartLines, !lines.isEmpty else {
            return nil
        }
        
        lines = lines.filter { line in
            if line.value.isEmpty {
                Log.error("DECIMAL VALIDATION FAILED - Dropping invalid AddToCart line: sku=\(line.sku), pid=\(line.pid), original_value=INVALID")
                return false
            }
            return true
        }
        
        guard !lines.isEmpty else {
            return nil
        }
        eventType = "monetate:context:AddToCart"
        self.cartLines = lines
    }
    static func merge (first: [CartLine], second: [CartLine]) -> [CartLine] {
        let merged = Array(Dictionary([first, second].joined().map { ($0.pid, $0)}, uniquingKeysWith: { $1 }).values)
        return merged
    }
}

public struct CartLine: Codable, Equatable {
    
    
    /** The unique identifier for the product. */
    public var sku: String
    /** The parent identifier for a related set of skus. */
    public var pid: String
    /** The number of products matching this SKU that are in the cart. */
    public var quantity: Int
    /** The currency of the item value. */
    public var currency: String
    /** The total value of the items. */
    public var value: String {
        get { _value }
        set { _value = DecimalNormalizer.normalizeValue(newValue) }
    }
    
    private var _value: String
    
    enum CodingKeys: String, CodingKey {
           case _value = "value"
           case sku, pid, quantity, currency
       }
        
    public init(sku: String, pid: String, quantity: Int, currency: String, value: String) {
        self.sku = sku
        self.pid = pid
        self.quantity = quantity
        self.currency = currency
        self._value = DecimalNormalizer.normalizeValue(value)
       // try! checkCartLineItem()
    }
    
    public init(sku: String, pid: String, quantity: Int, currency: String, value: Decimal) {
        self.sku = sku
        self.pid = pid
        self.quantity = quantity
        self.currency = currency
        self._value = DecimalNormalizer.normalizeDecimal(value)
    }
    
    public static func == (lhs: CartLine, rhs: CartLine) -> Bool {
        return lhs.sku == rhs.sku && lhs.pid == rhs.pid
    }
    
    func serialize () -> NSDictionary {
        var dic:[String:Any] = [:]
        let mirrored_object = Mirror(reflecting: self)
        for (_, attr) in mirrored_object.children.enumerated() {
            if let key = attr.label {
                dic.updateValue(attr.value, forKey: key)
            }
        }
        return dic as NSDictionary
    }
    
    func checkCartLineItem () throws {
        if (sku == "") {throw CartLineError.sku(description: "Invalid sku")}
        if (pid == "") {throw CartLineError.pid(description: "Invalid pid")}
        if (quantity < 0) {throw CartLineError.quantity(description: "Invalid quantity")}
        if (currency == "") {throw CartLineError.currency(description: "Invalid currency")}
        if (value == "") {throw CartLineError.value(description: "Invalid value")}
    }
}

enum CartLineError : Error {
    case sku(description: String)
    case pid(description: String)
    case quantity(description: String)
    case currency(description: String)
    case value(description: String)
}

extension Dictionary {
    mutating func merge(dict: [Key: Value]){
        for (k, v) in dict {
            updateValue(v, forKey: k)
        }
    }
    mutating func merge1(dict: [Key: Value]?){
        guard let dict = dict else {return}
        for (k, v) in dict {
            updateValue(v, forKey: k)
        }
    }
}

