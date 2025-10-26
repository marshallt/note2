//
//  ContentView.swift
//  note2
//
//  Created by Marshall Thames on 10/24/25.
//

import SwiftUI

// Load from the app bundle
func loadSchema() throws -> Schema {
    guard let url = Bundle.main.url(forResource: "example_schema", withExtension: "yaml") else {
        throw SchemaParser.SchemaError.fileNotFound("example_schema.yaml not found in bundle")
    }
    
    let yamlString = try String(contentsOf: url, encoding: .utf8)
    let parser = SchemaParser()
    return try parser.parseFromString(yamlString)
}

struct ContentView: View {
    @State var schemaCount = 0
    
    var body: some View {
        VStack {
            Text("Loaded \(schemaCount) entities")
            Button("Change") {
                schemaCount = 10000
            }
        }
        .padding()
        .task {
            exampleDataLoading()
        }
    }

}

#Preview {
    ContentView()
}
