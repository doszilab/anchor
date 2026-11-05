process ANCHOR {
    tag "${meta.id}"
    publishDir "${params.outdir}", mode: 'copy'

    input:
    tuple val(meta), path(fasta, stageAs: 'sequence.fa')
    path tool_dir, stageAs: 'predictor'
    path helpers, stageAs: 'helpers'
    val verbose

    output:
    tuple val(meta), path('*.anchor*.txt'), emit: predictions
    path '*.provenance.json', emit: provenance

    script:
    def suffix = verbose ? '.verbose' : ''
    def verboseFlag = verbose ? '--verbose' : ''
    """
    python3 -B '${helpers}/run_predictor.py' \
        --tool anchor --tool-dir '${tool_dir}' --fasta '${fasta}' \
        ${verboseFlag} --output '${meta.id}.anchor${suffix}.txt'
    """

    stub:
    """
    printf '# STUB ONLY: no ANCHOR predictions were calculated\n' > '${meta.id}.anchor.stub.txt'
    printf '{"tool":"anchor","stub":true}\n' > '${meta.id}.provenance.json'
    """
}
