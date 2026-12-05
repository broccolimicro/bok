# Repository guidance

## Collaboration

- Work as a colleague. Push back when evidence or reasoning points to a problem, explain the concern concretely, and revise your position when new evidence warrants it.

## C++ style

- Use portable C++. Report errors in evaluated code through diagnostics so compilation can continue.
- Pass inputs by value by default, including vectors expected to stay small. Pass large linked structures such as linked lists and maps, and vectors expected to grow large, by reference or pointer. Use a reference or pointer to const for input-only arguments, and a mutable reference or pointer for output or input/output arguments.
- Use C++20 and indent with tabs. Match the surrounding code for brace placement, spacing, include order, and `std::` qualification. Both `and`/`or`/`not` and `&&`/`||`/`!` appear in the codebase.
- Follow the naming of the API you are extending. `choy`, `sch`, and `phy` generally use PascalCase types and camelCase methods. `chp`, `petri`, `prs`, and `hse` generally use lowercase or snake_case, with exceptions in individual APIs.
- Keep library code in its existing namespace. Put declarations in the matching `.h` and non-template definitions in the `.cpp` where that is the local pattern. Keep template definitions visible in headers. Use `#pragma once` for new headers.
- Keep metaprogramming to a minimum. Prefer straightforward code and use templates where they serve a concrete purpose, such as extending an existing generic API.
- Use comments to explain invariants and domain assumptions. For a stored index, identify the container it references and any sentinel values. For physical or timing quantities, record the units when they are otherwise unclear.

## Algorithms

- When changing an existing algorithm, preserve the author's style and structure. Make the smallest set of edits that fully achieves the goal, and leave unrelated lines alone.
- For complex algorithms, establish the preconditions and invariants before relying on them. Verify them against the representation and callers, and handle valid inputs outside any narrower precondition.
- For heuristics that tackle NP-hard problems, document each assumption, why it is justified, and what it can cost in solution quality. Trace each assumption through the later steps that depend on it, including pruning, fallback paths, and construction of the final result. Show why the result still meets the problem's correctness requirements. Heuristics may sacrifice optimality and must preserve correctness.

## Graph and circuit changes

- When adding, removing, reordering, or merging indexed entries, check all dependent references. Use existing mappings and remapping APIs where available, and keep connectivity and derived state consistent with the underlying data.
- Preserve ordering and uniqueness where callers rely on them. Check for binary searches, set algorithms, and comparisons that assume canonical order before changing how a collection is built or updated.
- Preserve the semantics of the representation being edited. For graph and simulation changes, check transition enablement and firing. For circuit and layout changes, check net connectivity, signal polarity, timing, and coordinate units as applicable.
- Use the shared diagnostic helpers where the surrounding code uses them. Keep optional progress and debugging output behind the existing flags.

## Verification

- Use the affected library's Makefile and existing GoogleTest suite where available. Check the Makefile for the test target and how to run the resulting binary.
- For changes to shared code such as `petri` or to conversions between representations, check the affected downstream callers and their tests as well.
