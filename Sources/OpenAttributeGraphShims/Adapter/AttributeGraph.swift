//
//  AttributeGraph.swift
//  OpenAttributeGraphShims

#if OPENATTRIBUTEGRAPH_ATTRIBUTEGRAPH

@_exported public import AttributeGraph
#if os(iOS) && !targetEnvironment(simulator)
@_exported public import _AttributeGraphDeviceSwiftShims
#endif

public typealias OAGAttributeInfo = AGAttributeInfo
public typealias OAGCachedValueOptions = AGCachedValueOptions
public typealias OAGChangedValueFlags = AGChangedValueFlags
public typealias OAGInputOptions = AGInputOptions
public typealias OAGValue = AGValue
public typealias OAGValueOptions = AGValueOptions

public let attributeGraphVendor = AttributeGraphVendor.ag

@inline(__always)
@inlinable
public func OAGGraphGetValue<Value>(
    _ attribute: AnyAttribute,
    options: OAGValueOptions = [],
    type: Value.Type = Value.self
) -> OAGValue {
    __AGGraphGetValue(attribute, options, Metadata(type))
}

#endif
