include { PREPARE_TOOL } from './modules/local/prepare_tool/main'
include { PREPARE_FASTA } from './modules/local/prepare_fasta/main'
include { ANCHOR } from './modules/local/anchor/main'

workflow {
    if (params.help) {
        log.info "Original ANCHOR: nextflow run doszilab/anchor --input 'proteins.fasta' -profile docker"
        log.info "Workflow structure test without the predictor: nextflow run . -profile test -stub-run --outdir results-stub"
        return
    }
    if (!params.input) {
        error 'Missing --input. Supply a FASTA file/glob, or use -profile test.'
    }
    def verboseText = params.verbose.toString().trim().toLowerCase()
    if (!['true', 'false', '1', '0', 'yes', 'no'].contains(verboseText)) {
        error 'Invalid --verbose. Use true or false.'
    }
    def verbose = ['true', '1', 'yes'].contains(verboseText)
    if (!workflow.stubRun && !file("${params.tool_dir}/anchor.c").exists()) {
        error 'Original ANCHOR source is missing. Use a complete repository checkout or --tool_dir /path/to/original/distribution'
    }

    // Reject colliding source stems before publishing any results.
    ch_sources = channel.fromPath(params.input, checkIfExists: true, type: 'file')
        .collect()
        .flatMap { files ->
            def stems = files.collect { fasta -> fasta.baseName.replaceAll(/[^A-Za-z0-9_.-]/, '_') }
            if (stems.unique(false).size() != stems.size()) {
                error 'Input filenames have colliding stems. Rename them or run them separately.'
            }
            files.sort { fasta -> fasta.toString() }.collect { fasta ->
                tuple([id: fasta.baseName.replaceAll(/[^A-Za-z0-9_.-]/, '_')], fasta)
            }
        }

    def helpers = file("${projectDir}/scripts")
    def originalTool = workflow.stubRun ? file("${projectDir}/tests/data") : file(params.tool_dir, checkIfExists: true)
    PREPARE_TOOL(originalTool, helpers, 'anchor')
    PREPARE_FASTA(ch_sources, helpers)
    ch_records = PREPARE_FASTA.out.records
        .flatten()
        .map { fasta -> tuple([id: fasta.baseName], fasta) }

    ANCHOR(ch_records, PREPARE_TOOL.out.tool, helpers, verbose)
    ANCHOR.out.predictions.view { meta, prediction ->
        "Original anchor result for ${meta.id}: ${prediction.name}"
    }
}
