//
//  GraphCompatibilityTests.swift
//  OpenAttributeGraphCompatibilityTests

import Foundation
import Testing

@MainActor
struct GraphCompatibilityTests {
    @Test
    func graphCreate() throws {
        _ = Graph()
    }

    @Test
    func graphCreateShared() throws {
        let graph = Graph()
        _ = Graph(shared: graph)
        _ = Graph(shared: nil)
    }

    #if canImport(Darwin)
    @Test(.disabled(if: !compatibilityTestEnabled, "Not implemented on OAG"))
    func graphArchiveJSON() throws {
        struct Graphs: Codable {
            var version: Int
            var graphs: [Graph]
            struct Graph: Codable {}
        }
        let name = "empty_graph.json"
        name.withCString { Graph.archiveJSON(name: $0) }
        let url = if #available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *) {
            URL(filePath: NSTemporaryDirectory().appending(name))
        } else {
            URL(fileURLWithPath: NSTemporaryDirectory().appending(name))
        }
        let data = try Data(contentsOf: url)
        let graphs = try JSONDecoder().decode(Graphs.self, from: data)
        #expect(graphs.version == 2)
    }

    @Test(.disabled(if: !compatibilityTestEnabled, "Not implemented on OAG"))
    func graphDescriptionDict() throws {
        let description = try #require(Graph.description(
            nil,
            options: [
                DescriptionOption.format: Graph.descriptionFormatDictionary
            ] as NSDictionary
        ))
        let dic = description as! [String: AnyHashable]
        #expect(dic["version"] as? UInt32 == 2)
        #expect((dic["graphs"] as? NSArray)?.count == 0)
    }

    @Test(.disabled(if: !compatibilityTestEnabled, "Not implemented on OAG"))
    func graphDescriptionDot() throws {
        let options = NSMutableDictionary()
        options[DescriptionOption.format] = Graph.descriptionFormatDot
        #expect(Graph.description(nil, options: options) == nil)
        let graph = Graph()
        let description = try #require(Graph.description(graph, options: options))
        let dotGraph = description as! String
        let expectedEmptyDotGraph = #"""
        digraph {
        }

        """#
        #expect(dotGraph == expectedEmptyDotGraph)
    }

    @Test
    func graphCallback() {
        let graph = Graph()
        graph.onUpdate {
            print("Update")
        }
        graph.onInvalidation { attr in
            print("Invalidate \(attr)")
        }
    }

    @Test(.disabled(if: !compatibilityTestEnabled, "Not implemented on OAG"))
    func counter() {
        let graph = Graph()
        #expect(graph.mainUpdates == 0)
    }
    #endif

    @Test(.disabled(if: !compatibilityTestEnabled, "Not implemented on OAG"))
    func beginDeferringSubgraphInvalidation() {
        let graph = Graph()

        let wasDeferring1 = graph.beginDeferringSubgraphInvalidation()
        #expect(wasDeferring1 == false)

        let wasDeferring2 = graph.beginDeferringSubgraphInvalidation()
        #expect(wasDeferring2 == true)

        graph.endDeferringSubgraphInvalidation(wasDeferring: wasDeferring2)
        graph.endDeferringSubgraphInvalidation(wasDeferring: wasDeferring1)
    }

    @Test(.disabled(if: !compatibilityTestEnabled, "Not implemented on OAG"))
    func anyInputsChangedExcluding() {
        struct CheckRule: StatefulRule {
            @Attribute var a: Int
            @Attribute var b: Int
            var excludeA: Bool
            var excludeBoth: Bool
            var excludeEmpty: Bool

            typealias Value = Bool

            mutating func updateValue() {
                _ = a
                _ = b
                if excludeEmpty {
                    value = Graph.anyInputsChanged(excluding: nil, count: 0)
                } else if excludeBoth {
                    value = withUnsafeBytes(of: ($a.identifier, $b.identifier)) {
                        let buffer = $0.bindMemory(to: AnyAttribute.self)
                        return Graph.anyInputsChanged(excluding: buffer.baseAddress, count: buffer.count)
                    }
                } else if excludeA {
                    value = Graph.anyInputsChanged(excluding: &_a.identifier, count: 1)
                } else {
                    value = Graph.anyInputsChanged(excluding: &_b.identifier, count: 1)
                }
            }
        }

        let graph = Graph()
        let subgraph = Subgraph(graph: graph)
        subgraph.apply {
            let a = Attribute(value: 1)
            let b = Attribute(value: 2)
            let check = Attribute(CheckRule(a: a, b: b, excludeA: false, excludeBoth: false, excludeEmpty: false))

            // Initial evaluation establishes input edges
            _ = check.value

            // Mutate only `a`, exclude `a` -> no other inputs changed
            a.value = 10
            check.mutateBody(as: CheckRule.self, invalidating: true) {
                $0.excludeA = true
                $0.excludeBoth = false
                $0.excludeEmpty = false
            }
            #expect(check.value == false)

            // Mutate `a`, exclude `b` -> `a` changed and is not excluded
            a.value = 20
            check.mutateBody(as: CheckRule.self, invalidating: true) {
                $0.excludeA = false
                $0.excludeBoth = false
                $0.excludeEmpty = false
            }
            #expect(check.value == true)

            // Mutate `a` and `b`, exclude both -> no other inputs changed
            a.value = 30
            b.value = 40
            check.mutateBody(as: CheckRule.self, invalidating: true) {
                $0.excludeA = false
                $0.excludeBoth = true
                $0.excludeEmpty = false
            }
            #expect(check.value == false)

            // Mutate `a`, exclude empty buffer (nil baseAddress, count 0) -> changed
            a.value = 50
            check.mutateBody(as: CheckRule.self, invalidating: true) {
                $0.excludeA = false
                $0.excludeBoth = false
                $0.excludeEmpty = true
            }
            #expect(check.value == true)
        }
        subgraph.invalidate()
        graph.invalidate()
    }
}
