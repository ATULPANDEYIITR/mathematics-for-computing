"use strict";

/*
 * Systems of Linear Equations
 * Gaussian Elimination, Row Reduction, and Matrix Rank
 *
 * Node.js 18+
 * No external dependencies.
 *
 * This implementation uses:
 * - Partial pivoting
 * - EventEmitter for row-operation events
 * - Map for pivot and variable metadata
 * - Promise-based batch processing
 * - Immutable result objects
 * - Residual validation
 * - Rank-based solution classification
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");

class LinearSystemError extends Error {
    constructor(message) {
        super(message);
        this.name = "LinearSystemError";
    }
}

const Classification = Object.freeze({
    UNIQUE: "unique",
    INFINITE: "infinitely_many",
    INCONSISTENT: "inconsistent"
});

class LinearSystem {
    constructor(name, coefficients, constants) {
        this.name = name;
        this.coefficients = coefficients.map(row => [...row]);
        this.constants = [...constants];
        this.validate();
        Object.freeze(this.constants);
        Object.freeze(this.coefficients);
    }

    validate() {
        if (!Array.isArray(this.coefficients) ||
            this.coefficients.length === 0) {
            throw new LinearSystemError("At least one equation is required.");
        }

        if (!Array.isArray(this.constants) ||
            this.constants.length !== this.coefficients.length) {
            throw new LinearSystemError(
                "Equation and constant counts must match."
            );
        }

        const columns = this.coefficients[0].length;

        if (!columns) {
            throw new LinearSystemError("At least one variable is required.");
        }

        for (const row of this.coefficients) {
            if (!Array.isArray(row) || row.length !== columns) {
                throw new LinearSystemError("Invalid matrix dimensions.");
            }

            for (const value of row) {
                if (!Number.isFinite(value)) {
                    throw new LinearSystemError(
                        "Matrix values must be finite numbers."
                    );
                }
            }
        }

        for (const value of this.constants) {
            if (!Number.isFinite(value)) {
                throw new LinearSystemError(
                    "Constants must be finite numbers."
                );
            }
        }
    }
}

class GaussianEliminationEngine extends EventEmitter {
    constructor({ tolerance = 1e-10 } = {}) {
        super();

        if (!Number.isFinite(tolerance) || tolerance <= 0) {
            throw new LinearSystemError("Invalid numerical tolerance.");
        }

        this.tolerance = tolerance;
        this.sequence = 0;
    }

    emitOperation(type, row, otherRow = null, factor = null) {
        this.emit("rowOperation", Object.freeze({
            sequence: ++this.sequence,
            type,
            row,
            otherRow,
            factor
        }));
    }

    reduce(system) {
        if (!(system instanceof LinearSystem)) {
            throw new LinearSystemError("Expected a LinearSystem instance.");
        }

        const m = system.coefficients.length;
        const n = system.coefficients[0].length;
        const eps = this.tolerance;

        const matrix = system.coefficients.map(
            (row, i) => [...row, system.constants[i]]
        );

        const pivotMap = new Map();
        const pivotColumns = [];
        let pivotRow = 0;

        for (let col = 0; col < n && pivotRow < m; col++) {
            // Select the largest absolute pivot candidate.
            let selected = pivotRow;

            for (let row = pivotRow + 1; row < m; row++) {
                if (Math.abs(matrix[row][col]) >
                    Math.abs(matrix[selected][col])) {
                    selected = row;
                }
            }

            if (Math.abs(matrix[selected][col]) <= eps) {
                continue;
            }

            if (selected !== pivotRow) {
                [matrix[selected], matrix[pivotRow]] =
                    [matrix[pivotRow], matrix[selected]];

                this.emitOperation("swap", pivotRow, selected);
            }

            const pivot = matrix[pivotRow][col];

            for (let j = 0; j <= n; j++) {
                matrix[pivotRow][j] /= pivot;
            }

            this.emitOperation(
                "scale",
                pivotRow,
                null,
                1 / pivot
            );

            for (let row = 0; row < m; row++) {
                if (row === pivotRow) continue;

                const factor = matrix[row][col];

                if (Math.abs(factor) <= eps) {
                    matrix[row][col] = 0;
                    continue;
                }

                for (let j = 0; j <= n; j++) {
                    matrix[row][j] -=
                        factor * matrix[pivotRow][j];
                }

                this.emitOperation(
                    "eliminate",
                    row,
                    pivotRow,
                    -factor
                );
            }

            pivotMap.set(col, pivotRow);
            pivotColumns.push(col);
            pivotRow++;
        }

        // Remove insignificant floating-point residues.
        for (const row of matrix) {
            for (let col = 0; col <= n; col++) {
                if (Math.abs(row[col]) <= eps) {
                    row[col] = 0;
                }
            }
        }

        const coefficientRank = pivotColumns.length;

        const inconsistent = matrix.some(row =>
            row.slice(0, n).every(value => Math.abs(value) <= eps) &&
            Math.abs(row[n]) > eps
        );

        const augmentedRank =
            coefficientRank + Number(inconsistent);

        let classification;
        let solution = null;

        if (inconsistent) {
            classification = Classification.INCONSISTENT;
        } else if (coefficientRank === n) {
            classification = Classification.UNIQUE;
            solution = Array(n).fill(0);

            for (const [column, row] of pivotMap) {
                solution[column] = matrix[row][n];
            }
        } else {
            classification = Classification.INFINITE;
        }

        const pivotSet = new Set(pivotColumns);
        const freeVariables = Array.from(
            { length: n },
            (_, i) => i
        ).filter(i => !pivotSet.has(i));

        const result = {
            systemName: system.name,
            coefficientRank,
            augmentedRank,
            classification,
            solution: solution ? Object.freeze(solution) : null,
            rref: Object.freeze(
                matrix.map(row => Object.freeze([...row]))
            ),
            pivotColumns: Object.freeze([...pivotColumns]),
            freeVariables: Object.freeze(freeVariables),
            pivotMap: Object.freeze(Object.fromEntries(pivotMap))
        };

        return Object.freeze(result);
    }
}

class SolutionVerifier {
    static verify(system, solution, tolerance = 1e-8) {
        if (!solution ||
            solution.length !== system.coefficients[0].length) {
            return false;
        }

        return system.coefficients.every((row, i) => {
            const actual = row.reduce(
                (sum, value, j) => sum + value * solution[j],
                0
            );

            return Math.abs(actual - system.constants[i]) <=
                tolerance * Math.max(1, Math.abs(system.constants[i]));
        });
    }
}

class BatchProcessor {
    constructor(engine) {
        this.engine = engine;
    }

    async process(systems) {
        if (!Array.isArray(systems)) {
            throw new LinearSystemError("Expected an array of systems.");
        }

        // Each system is isolated so one invalid item does not
        // invalidate the entire batch.
        return Promise.all(systems.map(async system => {
            try {
                await Promise.resolve();

                return {
                    success: true,
                    result: this.engine.reduce(system)
                };
            } catch (error) {
                return {
                    success: false,
                    name: system?.name ?? "unknown",
                    error: error.message
                };
            }
        }));
    }
}

function display(result) {
    console.log(`\n${result.systemName}`);
    console.log("---------------------------------------");
    console.log("Coefficient rank:", result.coefficientRank);
    console.log("Augmented rank:", result.augmentedRank);
    console.log("Classification:", result.classification);
    console.log("RREF:", result.rref);
    console.log("Pivot columns:", result.pivotColumns);
    console.log("Free variables:", result.freeVariables);

    if (result.solution) {
        console.log("Solution:", result.solution);
    }
}

async function main() {
    const systems = [
        new LinearSystem(
            "Unique solution",
            [[2, 1], [1, -1]],
            [5, 1]
        ),
        new LinearSystem(
            "Infinite solutions",
            [[1, 2], [2, 4]],
            [3, 6]
        ),
        new LinearSystem(
            "Inconsistent system",
            [[1, 2], [2, 4]],
            [3, 7]
        ),
        new LinearSystem(
            "Overdetermined system",
            [[1, 1], [2, 1], [3, 2]],
            [3, 4, 7]
        )
    ];

    const engine = new GaussianEliminationEngine();

    engine.on("rowOperation", event => {
        console.log(
            `[ROW ${event.sequence}] ${event.type}:`,
            event
        );
    });

    const batch = new BatchProcessor(engine);
    const results = await batch.process(systems);

    for (const item of results) {
        if (item.success) {
            display(item.result);
        } else {
            console.error(item.error);
        }
    }

    // Verify the unique solution against the original equations.
    const unique = results[0].result;

    if (!SolutionVerifier.verify(systems[0], unique.solution)) {
        throw new LinearSystemError("Residual verification failed.");
    }

    console.log("\nResidual verification passed.");

    // Independent automated checks.
    const infinite = results[1].result;
    const inconsistent = results[2].result;

    console.assert(
        infinite.classification === Classification.INFINITE
    );

    console.assert(
        infinite.coefficientRank === 1 &&
        infinite.augmentedRank === 1
    );

    console.assert(
        inconsistent.classification === Classification.INCONSISTENT
    );

    console.assert(
        inconsistent.augmentedRank >
        inconsistent.coefficientRank
    );

    // Demonstrate persistence of computed results.
    const report = results
        .filter(item => item.success)
        .map(item => ({
            system: item.result.systemName,
            rank: item.result.coefficientRank,
            augmentedRank: item.result.augmentedRank,
            classification: item.result.classification,
            solution: item.result.solution
        }));

    const outputPath = "linear_system_report.json";

    await fs.writeFile(
        outputPath,
        JSON.stringify(report, null, 2),
        { encoding: "utf8", mode: 0o600 }
    );

    console.log(`Report saved to ${outputPath}`);

    console.log("\nAll assertions completed.");
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
