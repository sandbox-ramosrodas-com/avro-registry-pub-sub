import org.apache.avro.Schema;
import org.apache.avro.SchemaCompatibility;
import org.apache.avro.SchemaCompatibility.SchemaCompatibilityType;
import org.apache.avro.SchemaCompatibility.SchemaPairCompatibility;

import java.nio.file.Files;
import java.nio.file.Paths;

// Checks BACKWARD compatibility (Confluent's terminology) for each changed
// schema: can a reader using the NEW schema decode data written by the OLD
// schema? That's what matters when a schema change ships before every
// producer has redeployed - old messages are still on the wire.
//
// Uses org.apache.avro.SchemaCompatibility directly rather than a
// hand-rolled or third-party check, so "compatible" here means exactly what
// Pub/Sub's own Avro decoding will do at runtime, not an approximation of it.
public class CheckAvroCompatibility {
  public static void main(String[] args) throws Exception {
    if (args.length == 0 || args.length % 3 != 0) {
      System.err.println("usage: CheckAvroCompatibility <label> <old.avsc> <new.avsc> [...]");
      System.exit(2);
    }

    boolean anyIncompatible = false;

    for (int i = 0; i < args.length; i += 3) {
      String label = args[i];
      String oldPath = args[i + 1];
      String newPath = args[i + 2];

      Schema oldSchema = new Schema.Parser().parse(new String(Files.readAllBytes(Paths.get(oldPath))));
      Schema newSchema = new Schema.Parser().parse(new String(Files.readAllBytes(Paths.get(newPath))));

      SchemaPairCompatibility result = SchemaCompatibility.checkReaderWriterCompatibility(newSchema, oldSchema);

      if (result.getType() != SchemaCompatibilityType.COMPATIBLE) {
        anyIncompatible = true;
        System.err.println("INCOMPATIBLE: " + label);
        System.err.println("  " + result.getDescription());
      } else {
        System.out.println("compatible: " + label);
      }
    }

    if (anyIncompatible) {
      System.exit(1);
    }
  }
}
